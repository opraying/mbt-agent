// expect: ok
// The same block as the argument of the free function `scoped` (or of the method called as a function) gets its expected type.

///|
fn case() -> @Effect.Effect[Int32, E1, @Effect.NoEnv] {
  @Effect.scoped(
    @Effect.gen(g => {
      let a = g.bind(
        @Effect.acquire_release(@Effect.succeed(1), fn(_) {
          @Effect.succeed(())
        }),
      )
      a + g.bind(f1(1))
    }),
  )
}

///|
fn method_as_function() -> @Effect.Effect[Int32, E1, @Effect.NoEnv] {
  @Effect.Effect::scoped(
    @Effect.gen(g => {
      let a = g.bind(
        @Effect.acquire_release(@Effect.succeed(1), fn(_) {
          @Effect.succeed(())
        }),
      )
      a + g.bind(f1(1))
    }),
  )
}
