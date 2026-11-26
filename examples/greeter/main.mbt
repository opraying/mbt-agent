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
  a : Int32
  b : Int32
}

///|
/// An agent with a tool: `AgentTool` pairs the tool with its MoonBit handler, so the agent
/// carries its own handlers and runs in the same environment as `greeter`.
fn calculator(calls : Array[Int32]) -> @Agent.Agent[String, Int32] {
  let params : @Schema.Schema[AddInput, @Schema.Wire] = @Schema.struct2(
    fn(a, b) -> AddInput { { a, b, } },
    @Schema.field("a", @Schema.int(), fn(x) { x.a }),
    @Schema.field("b", @Schema.int(), fn(x) { x.b }),
  )
  let add = @Agent.AgentTool::new(
    @Ai.Tool::make(
      "add",
      description="Sum two integers",
      parameters=params,
      success=@Schema.int(),
    ),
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
async fn main {
  let calls : Array[Int32] = []
  let (greeted, calculated) = @Effect.gen(g => {
      let greet_env = @AgentTesting.scripted_layer([
        @AgentTesting.ScriptedTurn::Output(Json::string("Hello, Ada!")),
      ])
      let greeted = greeter().run("Ada").provide_layer(greet_env).bind(g)
      let calc_env = @AgentTesting.scripted_layer([
        @AgentTesting.ScriptedTurn::ToolCall(id="call-1", name="add", params={
          "a": 2,
          "b": 3,
        }),
        @AgentTesting.ScriptedTurn::Output(Json::number(5.0)),
      ])
      let calculated = calculator(calls)
        .run("What is 2 + 3?")
        .provide_layer(calc_env)
        .bind(g)
      (greeted, calculated)
    })
    |> @Async.wait
  match (greeted.finish_reason, calculated.output, calls.length()) {
    (_, 5, 1) => {
      println(
        "greeter: output=\{greeted.output} turns=\{greeted.turns} finish=\{greeted.finish_reason} model_calls=\{greeted.usage.model_calls}",
      )
      println(
        "calculator: output=\{calculated.output} turns=\{calculated.turns} tool_calls=\{calls.length()}",
      )
    }
    (reason, output, n) =>
      abort("unexpected run finish=\{reason} output=\{output} calls=\{n}")
  }
}
