///|
fn main {
  let _layer : @Effect.Layer[@Agent.InMemoryProvided, Error, Unit] = @Agent.in_memory_layer()
  ignore(_layer)
  println("agent in-memory layer")
}
