// expect: ok
// `from_infallible` gives an infallible effect any error type; `g.bind_ok` binds it without raising.

///|
fn[R] count() -> @Effect.Effect[Int32, @Effect.NoError, R] {
  @Effect.succeed(3)
}

///|
fn[R] case() -> @Effect.Effect[Int32, E1, R] {
  @Effect.gen(g => {
    g.bind(f1(1)) + g.bind(count().from_infallible()) + g.bind_ok(count())
  })
}
