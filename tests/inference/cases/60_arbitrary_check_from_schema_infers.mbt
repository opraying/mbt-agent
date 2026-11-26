// expect: ok

///|
fn[R : HasDb] prop_check_infers() -> @Effect.Effect[
  Unit,
  @Testing.PropertyFailure,
  R,
] {
  let arb = @Testing.Arbitrary::from_schema(@Schema.int())
  arb.check(
    n => f1(if n > 0 { n } else { 1 }).zip(db()).map(p => p.0 + p.1.n > 0),
    runs=8,
  )
}
