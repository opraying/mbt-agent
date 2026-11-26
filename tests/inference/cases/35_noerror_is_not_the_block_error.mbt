// expect: error 4014 Mismatch
// An Effect[_, NoError, _] is monomorphic: `bind` rejects it in a block that fails with E1 (and `bind_other` would raise NoError there, error 4118).

///|
fn[R] count() -> @Effect.Effect[Int32, @Effect.NoError, R] {
  @Effect.succeed(3)
}

///|
fn[R] case() -> @Effect.Effect[Int32, E1, R] {
  @Effect.gen(g => g.bind(f1(1)) + g.bind(count()))
}
