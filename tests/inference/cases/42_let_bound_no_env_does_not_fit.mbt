// expect: error 4014 Mismatch
// LIMIT: the same block without `relax`.

///|
fn[R : HasLog] case() -> @Effect.Effect[Int32, E1, R] {
  let ready : @Effect.Effect[Int32, E1, @Effect.NoEnv] = f1(1)
  @Effect.gen(g => {
    g.bind(log("x"))
    g.bind(ready)
  })
}
