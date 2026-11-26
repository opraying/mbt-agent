// expect: error 4018 HasScope

///|
fn missing_scope_for_pubsub(
  hub : @State.PubSub[Int],
) -> @Effect.Effect[@State.Subscription[Int], E1, @Effect.NoEnv] {
  hub.subscribe()
}
