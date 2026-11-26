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
  ])
  let program : @Effect.Effect[(@Agent.RunResult[String], Int), Error, @AgentTesting.ScriptedAgentEnv] = @Effect.gen(g => {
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
  ])
  let outcome = try {
    let _ = @Async.wait(greeter.run("Ada").provide_layer(env))
    "succeeded"
  } catch {
    @Agent.AgentOutputError(..) => "output error"
    e => "other: \{e}"
  }
  assert_eq(outcome, "output error")
}
