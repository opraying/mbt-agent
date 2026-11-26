// expect: error 4014 Mismatch
// LIMIT: a function around `gen` does not help an un-annotated `let`: there is still no expected type.

///|
fn case() -> @Effect.Effect[Int32, E1, @Effect.NoEnv] {
  let inner = @Effect.scoped(
    @Effect.gen(g => {
      let a = g.bind(
        @Effect.acquire_release(@Effect.succeed(1), fn(_) {
          @Effect.succeed(())
        }),
      )
      a + g.bind(f1(1))
    }),
  )
  inner.map(n => n + 1)
}
