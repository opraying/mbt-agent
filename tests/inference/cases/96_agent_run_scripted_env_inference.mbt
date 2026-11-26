// expect: ok
// import: Agent AgentTesting

///|
fn greeter() -> @Agent.Agent[String, String] {
  @Agent.Agent::new(
    "greeter",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Greet.",
  )
}

///|
fn run_offline() -> @Effect.Effect[String, Error, @Effect.NoEnv] {
  let env : @Effect.Layer[@AgentTesting.ScriptedAgentEnv, Error, @Effect.NoEnv] = @AgentTesting.scripted_layer([
      Output(Json::string("hi")),
    ],
  )
  greeter().run("Ada").map(fn(r) { r.output }).provide_layer(env)
}
