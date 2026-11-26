///|
/// The in-memory layer's output is the phantom bundle of the three services it
/// provides. `provide_layer` can discharge an effect whose requirement is that
/// bundle; each `Has*` proof reads a field.
test "in-memory layer output names its services" {
  let layer : @Effect.Layer[@Agent.InMemoryProvided, Error, Unit] = @Agent.in_memory_layer()
  let program : @Effect.Effect[@Agent.Store, Error, @Agent.InMemoryProvided] = @Agent.store()
  let provided : @Effect.Effect[@Agent.Store, Error, Unit] = program.provide_layer(
    layer,
  )
  ignore(provided)
}
