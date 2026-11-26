// expect: error 4018 HasToolHandlers
// import: Agent AgentTesting

///|
fn run_tools(
  toolkit : @Ai.Toolkit,
) -> @Effect.Effect[
  @Agent.RunResult[String],
  Error,
  @AgentTesting.ScriptedAgentEnv,
] {
  @Agent.ToolAgent::new(
    "helper",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Use tools.",
    toolkit~,
  ).run("go")
}
