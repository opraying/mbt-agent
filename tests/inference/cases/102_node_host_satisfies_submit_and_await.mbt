// expect: ok
// import: Agent AgentPlatformNode

///|
/// The Node host's environment satisfies both `submit` and `await_settled`, and the settled
/// output has the agent's output type.
fn submit_and_wait(
  agent : @Agent.Agent[String, Int32],
) -> @Effect.Effect[
  @Agent.Settled[Int32],
  Error,
  @AgentPlatformNode.NodeDurableHostProvided,
] {
  agent
  .submit("hi", thread_id="t", idempotency_key="k")
  .flat_map(fn(receipt) { agent.await_settled(receipt) })
}
