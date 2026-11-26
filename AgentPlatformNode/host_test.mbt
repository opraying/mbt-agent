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
  let host : @Effect.Layer[@AgentPlatformNode.NodeDurableHostProvided, Error, @Effect.NoEnv] = @AgentPlatformNode.node_host_layer(
    [
      greeter.register(
        model=@AgentTesting.scripted_model_layer([Output(Json::string("Hello, Ada!"))]),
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
    let receipt = greeter.submit("Ada", thread_id="t-1", idempotency_key="k-1").bind(g)
    let again = greeter.submit("Ada", thread_id="t-1", idempotency_key="k-1").bind(g)
    let settled = greeter.await_settled(receipt).bind(g)
    let failed = failing
      .submit("Bob", thread_id="t-2", idempotency_key="k-2")
      .flat_map(fn(r) { failing.await_settled(r) })
      .bind(g)
    (receipt, again, settled, failed)
  })
  let (receipt, again, settled, failed) = @Async.wait(program.provide_layer(host))
  assert_eq(again.submission_id(), receipt.submission_id())
  assert_eq(receipt.thread_id(), "t-1")
  assert_eq(settled.submission_id, receipt.submission_id())
  assert_true(settled.outcome is Completed("Hello, Ada!"))
  assert_eq(settled.usage.model_calls, 1)
  assert_true(settled.run_id is Some(_))
  guard failed.outcome is Failed(message~, ..) else { fail("expected Failed outcome") }
  assert_eq(message, "boom")
}