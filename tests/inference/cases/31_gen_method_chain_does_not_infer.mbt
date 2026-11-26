// expect: error 4014 Mismatch
// LIMIT: `gen(...).scoped()` gives the block no expected type; with an E-polymorphic first bind it falls back to E = Error, R = Unit.

///|
fn case() -> @Effect.Effect[Int32, E1, @Effect.NoEnv] {
  @Effect.gen(g => {
    let a = g.bind(
      @Effect.acquire_release(@Effect.succeed(1), fn(_) { @Effect.succeed(()) }),
    )
    a + g.bind(f1(1))
  }).scoped()
}
