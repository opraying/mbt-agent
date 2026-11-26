// expect: ok
// import: Agent AgentTesting

///|
/// An agent built with `tools~` (each `AgentTool` pairs a tool with its handler) runs in an
/// environment without `@Ai.ToolHandlers`: the handlers travel with the agent.
fn run_self_contained(
  tool : @Ai.Tool[String, String, @Effect.NoError],
) -> @Effect.Effect[
  @Agent.RunResult[String],
  Error,
  @AgentTesting.ScriptedAgentEnv,
] {
  let echo = @Agent.AgentTool::new(tool, fn(s) { @Effect.succeed(s) })
  let agent : @Agent.Agent[String, String] = @Agent.Agent::new(
    "echo",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Echo.",
    tools=[echo],
  )
  agent.run("hi")
}
