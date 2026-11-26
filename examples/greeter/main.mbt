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
