// Runtime tests: a typed @Agent.Agent run end to end against the scripted model.

///|
async test "Agent::run returns the scripted output and consumes the script" {
  let greeter : @Agent.Agent[String, String] = @Agent.Agent::new(
    "greeter",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Greet the user by name.",
  )
  assert_eq(greeter.id(), "greeter")
  let env : @Effect.Layer[@AgentTesting.ScriptedAgentEnv, Error, @Effect.NoEnv] = @AgentTesting.scripted_layer([
      Output(Json::string("Hello, Ada!")),
    ],
  )
  let program : @Effect.Effect[
    (@Agent.RunResult[String], Int32),
    Error,
    @AgentTesting.ScriptedAgentEnv,
  ] = @Effect.gen(g => {
    let result = greeter.run("Ada").bind(g)
    let model = @AgentTesting.scripted_model().bind(g)
    let left = model.remaining().bind(g)
    (result, left)
  })
  let (result, left) = @Async.wait(program.provide_layer(env))
  assert_eq(result.output, "Hello, Ada!")
  assert_eq(result.turns, 1)
  assert_eq(result.finish_reason, "model-stop")
  assert_eq(result.usage.model_calls, 1)
  assert_eq(left, 0)
}

///|
async test "Agent::run surfaces invalid model output as AgentOutputError" {
  let greeter : @Agent.Agent[String, String] = @Agent.Agent::new(
    "greeter",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Greet the user by name.",
  )
  let env : @Effect.Layer[@AgentTesting.ScriptedAgentEnv, Error, @Effect.NoEnv] = @AgentTesting.scripted_layer([
      Text("not json"),
    ],
  )
  let outcome = try {
    let _ = @Async.wait(greeter.run("Ada").provide_layer(env))
    "succeeded"
  } catch {
    @Agent.AgentOutputError(..) => "output error"
    e => "other: \{e}"
  }
  assert_eq(outcome, "output error")
}

///|
async test "Agent::stream emits typed run events ending in RunCompleted" {
  let greeter : @Agent.Agent[String, String] = @Agent.Agent::new(
    "greeter",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Greet the user by name.",
  )
  let env : @Effect.Layer[@AgentTesting.ScriptedAgentEnv, Error, @Effect.NoEnv] = @AgentTesting.scripted_layer([
      Output(Json::string("Hello, Ada!")),
    ],
  )
  let events = @Async.wait(
    greeter.stream("Ada").run_collect().provide_layer(env),
  )
  let tags = events.map(fn(e) {
    match e {
      RunStarted(..) => "RunStarted"
      TurnStarted(..) => "TurnStarted"
      TextDelta(_) => "TextDelta"
      TurnCompleted(finish_reason~, ..) => "TurnCompleted:\{finish_reason}"
      RunCompleted(output~, turns~) =>
        "RunCompleted:\{output.stringify()}:\{turns}"
      Other(tag~, ..) => "Other:\{tag}"
      _ => "?"
    }
  })
  assert_true(tags.contains("RunStarted"))
  assert_true(tags.contains("TextDelta"))
  assert_true(tags.contains("TurnCompleted:stop"))
  assert_eq(tags[tags.length() - 1], "RunCompleted:\"Hello, Ada!\":1")
}

///|
struct AddInput {
  a : Int32
  b : Int32
}

///|
async test "ToolAgent::run calls a MoonBit tool handler, then returns the scripted output" {
  let add_schema : @Schema.Schema[AddInput, @Schema.Wire] = @Schema.struct2(
    fn(a, b) -> AddInput { { a, b, } },
    @Schema.field("a", @Schema.int(), fn(x) { x.a }),
    @Schema.field("b", @Schema.int(), fn(x) { x.b }),
  )
  let add_tool = @Ai.Tool::make(
    "add",
    description="Sum two integers",
    parameters=add_schema,
    success=@Schema.int(),
  )
  let toolkit = @Ai.Toolkit::empty().add(add_tool)
  let calls : Array[Int32] = []
  let handlers : @Effect.Layer[
    @Effect.Provided[@Ai.ToolHandlers],
    Error,
    @AgentTesting.ScriptedAgentEnv,
  ] = toolkit.to_layer([
    add_tool.handler(fn(inp) {
      calls.push(inp.a + inp.b)
      @Effect.succeed(inp.a + inp.b)
    }),
  ])
  let calculator : @Agent.ToolAgent[String, Int32] = @Agent.ToolAgent::new(
    "calculator",
    input=@Schema.string(),
    output=@Schema.int(),
    instructions="Use the add tool.",
    toolkit~,
  )
  let env : @Effect.Layer[@AgentTesting.ScriptedToolEnv, Error, @Effect.NoEnv] = @AgentTesting.scripted_tool_layer(
    [
      ToolCall(id="call-1", name="add", params={ "a": 2, "b": 3 }),
      Output(Json::number(5.0)),
    ],
    handlers~,
  )
  let result = @Async.wait(calculator.run("what is 2 + 3?").provide_layer(env))
  assert_eq(calls, [5])
  assert_eq(result.output, 5)
  assert_eq(result.turns, 2)
}

///|
async test "Agent with AgentTools provides its own handlers (no HasToolHandlers needed)" {
  let add_schema : @Schema.Schema[AddInput, @Schema.Wire] = @Schema.struct2(
    fn(a, b) -> AddInput { { a, b, } },
    @Schema.field("a", @Schema.int(), fn(x) { x.a }),
    @Schema.field("b", @Schema.int(), fn(x) { x.b }),
  )
  let calls : Array[Int32] = []
  let add = @Agent.AgentTool::new(
    @Ai.Tool::make(
      "add",
      description="Sum two integers",
      parameters=add_schema,
      success=@Schema.int(),
    ),
    fn(inp) {
      calls.push(inp.a + inp.b)
      @Effect.succeed(inp.a + inp.b)
    },
  )
  let calculator : @Agent.Agent[String, Int32] = @Agent.Agent::new(
    "calculator",
    input=@Schema.string(),
    output=@Schema.int(),
    instructions="Use the add tool.",
    tools=[add],
  )
  let turns = [
    @AgentTesting.ScriptedTurn::ToolCall(id="call-1", name="add", params={
      "a": 4,
      "b": 5,
    }),
    Output(Json::number(9.0)),
  ]
  // run: only the plain scripted environment.
  let env : @Effect.Layer[@AgentTesting.ScriptedAgentEnv, Error, @Effect.NoEnv] = @AgentTesting.scripted_layer(
    turns,
  )
  let result = @Async.wait(calculator.run("4 + 5?").provide_layer(env))
  assert_eq(result.output, 9)
  // stream: same agent, events include the tool call.
  let env2 : @Effect.Layer[@AgentTesting.ScriptedAgentEnv, Error, @Effect.NoEnv] = @AgentTesting.scripted_layer(
    turns,
  )
  let events = @Async.wait(
    calculator.stream("4 + 5?").run_collect().provide_layer(env2),
  )
  let succeeded = events.filter(fn(e) {
    e is ToolCallSucceeded(tool_name="add", ..)
  })
  assert_eq(succeeded.length(), 1)
  assert_eq(calls, [9, 9])
}

///|
async test "a second run with thread_id continues the same thread" {
  let greeter : @Agent.Agent[String, String] = @Agent.Agent::new(
    "greeter",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Greet the user by name.",
  )
  let env : @Effect.Layer[@AgentTesting.ScriptedAgentEnv, Error, @Effect.NoEnv] = @AgentTesting.scripted_layer([
      Output(Json::string("Hello, Ada!")),
      Output(Json::string("Welcome back, Ada!")),
    ],
  )
  let program : @Effect.Effect[
    (@Agent.RunResult[String], @Agent.RunResult[String]),
    Error,
    @AgentTesting.ScriptedAgentEnv,
  ] = @Effect.gen(g => {
    let first = greeter.run("Ada").bind(g)
    let second = greeter.run("Ada again", thread_id=first.thread_id).bind(g)
    (first, second)
  })
  let (first, second) = @Async.wait(program.provide_layer(env))
  assert_eq(second.thread_id, first.thread_id)
  assert_true(second.run_id != first.run_id)
  assert_eq(second.output, "Welcome back, Ada!")
}
