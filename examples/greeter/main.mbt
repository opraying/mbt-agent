///|
/// The agent is written once against its capabilities; the environment decides which model
/// answers. Here a scripted model makes the run deterministic and offline.
fn greeter() -> @Agent.Agent[String, String] {
  @Agent.Agent::new(
    "greeter",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Greet the user by name in one short sentence.",
  )
}

///|
struct AddInput {
  a : Int
  b : Int
}

///|
/// An agent with a tool: `AgentTool` pairs the tool with its MoonBit handler, so the agent
/// carries its own handlers and runs in the same environment as `greeter`.
fn calculator(calls : Array[Int]) -> @Agent.Agent[String, Int] {
  let params : @Schema.Schema[AddInput, @Schema.Wire] = @Schema.struct2(
    fn(a, b) -> AddInput { { a, b } },
    @Schema.field("a", @Schema.int(), fn(x) { x.a }),
    @Schema.field("b", @Schema.int(), fn(x) { x.b }),
  )
  let add = @Agent.AgentTool::new(
    @Ai.Tool::make("add", description="Sum two integers", parameters=params, success=@Schema.int()),
    fn(i) {
      calls.push(i.a + i.b)
      @Effect.succeed(i.a + i.b)
    },
  )
  @Agent.Agent::new(
    "calculator",
    input=@Schema.string(),
    output=@Schema.int(),
    instructions="Use the add tool.",
    tools=[add],
  )
}

///|
fn calculator_program() -> @Effect.Effect[Unit, Error, @Effect.NoEnv] {
  let calls : Array[Int] = []
  let env : @Effect.Layer[@AgentTesting.ScriptedAgentEnv, Error, @Effect.NoEnv] = @AgentTesting.scripted_layer([
    ToolCall(id="call-1", name="add", params={ "a": 2, "b": 3 }),
    Output(Json::number(5.0)),
  ])
  let program : @Effect.Effect[Unit, Error, @Effect.NoEnv] = calculator(calls)
    .run("What is 2 + 3?")
    .map(fn(result) {
      println(
        "calculator: output=\{result.output} turns=\{result.turns} tool_calls=\{calls.length()}",
      )
    })
    .provide_layer(env)
  program
}

///|
fn main {
  let env : @Effect.Layer[@AgentTesting.ScriptedAgentEnv, Error, @Effect.NoEnv] = @AgentTesting.scripted_layer([
    Output(Json::string("Hello, Ada!")),
  ])
  let program : @Effect.Effect[Unit, Error, @Effect.NoEnv] = greeter()
    .run("Ada")
    .map(fn(result) {
      println(
        "greeter: output=\{result.output} turns=\{result.turns} finish=\{result.finish_reason} model_calls=\{result.usage.model_calls}",
      )
    })
    .provide_layer(env)
    .flat_map(fn(_) { calculator_program() })
  let done : @Effect.Effect[Unit, @Effect.NoError, @Effect.NoEnv] = program
    .exit()
    .map(fn(exit) {
      match exit {
        Success(_) => ()
        Failure(Fail(e)) => abort("greeter failed: \{e}")
        Failure(_) => abort("greeter died")
      }
    })
  ignore(done.run_fork())
}