// expect: error 4018 HasScope

///|
fn missing_scope_for_pubsub(
  hub : @State.PubSub[Int32],
) -> @Effect.Effect[@State.Subscription[Int32], E1, @Effect.NoEnv] {
  hub.subscribe()
}
