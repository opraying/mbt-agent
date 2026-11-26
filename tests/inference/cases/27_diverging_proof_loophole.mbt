// expect: ok
// LOOPHOLE: proofs are never called, so a diverging one is accepted. `impl HasDb for NoEnv` with panic() forges the requirement; the effect then dies at run time (service not found).

///|
impl HasDb for @Effect.NoEnv with db_cap(_self) {
  panic()
}

///|
fn case() -> Int raise {
  let e : @Effect.Effect[Int, E1, @Effect.NoEnv] = db().map(d => d.n)
  e.run_sync()
}
