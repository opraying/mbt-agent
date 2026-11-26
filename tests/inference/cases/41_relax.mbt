// expect: ok
// Type parameters are invariant: an Effect[_, _, NoEnv] or Layer[_, _, NoEnv] held in a `let` does not fit a block with requirements; `relax` (identity) makes "needs nothing" fit anywhere.

///|
fn[R : HasLog] case() -> @Effect.Effect[Int32, E1, R] {
  let ready : @Effect.Effect[Int32, E1, @Effect.NoEnv] = f1(1)
  @Effect.gen(g => {
    g.bind(log("x"))
    g.bind(ready.relax())
  })
}
