///|
extern "js" fn temp_sqlite_path() -> String =
  #| () => {
  #|   const dir = globalThis.process?.env?.TMPDIR ?? ".";
  #|   return dir.replace(/\/$/, "") + "/mbt-agent-host-" + Date.now() + "-" + Math.random().toString(36).slice(2) + ".sqlite";
  #| }

///|
extern "js" fn remove_sqlite(path : String) -> Unit =
  #| (path) => {
  #|   const fs = globalThis.process?.getBuiltinModule?.("node:fs");
  #|   for (const suffix of ["", "-wal", "-shm", "-journal"]) fs?.rmSync(path + suffix, { force: true });
  #| }

///|
fn greeter() -> @Agent.Agent[String, String] {
  @Agent.Agent::new(
    "greeter",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Greet the user by name.",
  )
}

///|
async test "durable submit settles with the typed output; resubmission is idempotent" {
  let greeter = greeter()
  let failing : @Agent.Agent[String, String] = @Agent.Agent::new(
    "failing",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Fail.",
  )
  let path = temp_sqlite_path()
  defer remove_sqlite(path)
  let host : @Effect.Layer[
    @AgentPlatformNode.NodeDurableHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @AgentPlatformNode.node_host_layer(
    [
      greeter.register(
        model=@AgentTesting.scripted_model_layer([
          Output(Json::string("Hello, Ada!")),
        ]),
      ),
      failing.register(model=@AgentTesting.scripted_model_layer([Fail("boom")])),
    ],
    filename=path,
  )
  let program : @Effect.Effect[
    (
      @Agent.Receipt,
      @Agent.Receipt,
      @Agent.Settled[String],
      @Agent.Settled[String],
    ),
    Error,
    @AgentPlatformNode.NodeDurableHostProvided,
  ] = @Effect.gen(g => {
    let receipt = greeter
      .submit("Ada", thread_id="t-1", idempotency_key="k-1")
      .bind(g)
    let again = greeter
      .submit("Ada", thread_id="t-1", idempotency_key="k-1")
      .bind(g)
    let settled = greeter.await_settled(receipt).bind(g)
    let records = greeter.observe(receipt).run_collect().bind(g)
    let kinds = records.map(fn(r) { r.kind })
    assert_eq(kinds[0], "ThreadCreated")
    assert_eq(kinds[kinds.length() - 1], "SubmissionSettled")
    assert_true(kinds.contains("UserInputRecorded"))
    // Resume after the first record: the rest, still ending at the settlement.
    let rest = greeter
      .observe(receipt, after=records[0].offset)
      .run_collect()
      .bind(g)
    assert_eq(rest.length(), records.length() - 1)
    assert_eq(rest[0].sequence, 2)
    let failed = failing
      .submit("Bob", thread_id="t-2", idempotency_key="k-2")
      .flat_map(fn(r) { failing.await_settled(r) })
      .bind(g)
    (receipt, again, settled, failed)
  })
  let (receipt, again, settled, failed) = @Async.wait(
    program.provide_layer(host),
  )
  assert_eq(again.submission_id(), receipt.submission_id())
  assert_eq(receipt.thread_id(), "t-1")
  assert_eq(settled.submission_id, receipt.submission_id())
  assert_true(settled.outcome is Completed("Hello, Ada!"))
  assert_eq(settled.usage.model_calls, 1)
  assert_true(settled.run_id is Some(_))
  guard failed.outcome is Failed(message~, ..) else {
    fail("expected Failed outcome")
  }
  assert_eq(message, "boom")
}

///|
struct AddInput {
  a : Int32
  b : Int32
}

///|
fn add_tool() -> @Ai.Tool[AddInput, Int32, @Effect.NoError] {
  let params : @Schema.Schema[AddInput, @Schema.Wire] = @Schema.struct2(
    fn(a, b) -> AddInput { { a, b, } },
    @Schema.field("a", @Schema.int(), fn(x) { x.a }),
    @Schema.field("b", @Schema.int(), fn(x) { x.b }),
  )
  @Ai.Tool::make(
    "add",
    description="Sum two integers",
    parameters=params,
    success=@Schema.int(),
  )
}

///|
async test "durable tool calls: AgentTool handlers and ToolAgent handler layers both run" {
  let calls : Array[Int32] = []
  let tool = add_tool()
  let handle = fn(i : AddInput) {
    calls.push(i.a + i.b)
    @Effect.succeed(i.a + i.b)
  }
  let calculator : @Agent.Agent[String, Int32] = @Agent.Agent::new(
    "calculator",
    input=@Schema.string(),
    output=@Schema.int(),
    instructions="Use the add tool.",
    tools=[@Agent.AgentTool::new(tool, handle)],
  )
  let toolkit = @Ai.Toolkit::empty().add(tool)
  let shared : @Agent.ToolAgent[String, Int32] = @Agent.ToolAgent::new(
    "shared-calculator",
    input=@Schema.string(),
    output=@Schema.int(),
    instructions="Use the add tool.",
    toolkit~,
  )
  let turns = [
    @AgentTesting.ScriptedTurn::ToolCall(id="call-1", name="add", params={
      "a": 2,
      "b": 3,
    }),
    Output(Json::number(5.0)),
  ]
  let path = temp_sqlite_path()
  defer remove_sqlite(path)
  let host : @Effect.Layer[
    @AgentPlatformNode.NodeDurableHostProvided,
    Error,
    @Effect.NoEnv,
  ] = @AgentPlatformNode.node_host_layer(
    [
      calculator.register(model=@AgentTesting.scripted_model_layer(turns)),
      shared.register(
        model=@AgentTesting.scripted_model_layer(turns),
        handlers=toolkit.to_layer([tool.handler(handle)]),
      ),
    ],
    filename=path,
  )
  let program : @Effect.Effect[
    (@Agent.Settled[Int32], @Agent.Settled[Int32]),
    Error,
    @AgentPlatformNode.NodeDurableHostProvided,
  ] = @Effect.gen(g => {
    let a = calculator
      .submit("2 + 3?", thread_id="t-a", idempotency_key="a")
      .flat_map(fn(r) { calculator.await_settled(r) })
      .bind(g)
    let b = shared
      .submit("2 + 3?", thread_id="t-b", idempotency_key="b")
      .flat_map(fn(r) { shared.await_settled(r) })
      .bind(g)
    (a, b)
  })
  let (a, b) = @Async.wait(program.provide_layer(host))
  assert_true(a.outcome is Completed(5))
  assert_true(b.outcome is Completed(5))
  assert_eq(calls, [5, 5])
}
