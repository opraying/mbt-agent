// expect: error 4018 HasDurableAgentRuntime
// import: Agent AgentTesting

///|
/// `submit` needs a durable host in the environment: the plain scripted environment (model +
/// in-memory history) is enough for `run`, not for durable submission.
fn submit_without_host(
  agent : @Agent.Agent[String, String],
) -> @Effect.Effect[@Agent.Receipt, Error, @AgentTesting.ScriptedAgentEnv] {
  agent.submit("hi", thread_id="t", idempotency_key="k")
}
