// expect: ok
// A pipeline is checked like a call: `gen(...) |> scoped |> timeout(20)` chains and still infers, with free functions and with method paths.

///|
fn case() -> @Effect.Effect[Int32?, E1, @Effect.NoEnv] {
  @Effect.gen(g => {
    let a = g.bind(
      @Effect.acquire_release(@Effect.succeed(1), fn(_) { @Effect.succeed(()) }),
    )
    a + g.bind(f1(1))
  })
  |> @Effect.scoped
  |> @Effect.timeout(20)
}

///|
fn method_paths() -> @Effect.Effect[Int32?, E1, @Effect.NoEnv] {
  @Effect.gen(g => {
    let a = g.bind(
      @Effect.acquire_release(@Effect.succeed(1), fn(_) { @Effect.succeed(()) }),
    )
    a + g.bind(f1(1))
  })
  |> @Effect.Effect::scoped
  |> @Effect.Effect::timeout(20)
}
