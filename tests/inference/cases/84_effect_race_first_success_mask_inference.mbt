// expect: ok

///|
fn[R : HasDb] effect_race_first_and_masks() -> @Effect.Effect[Int32, E1, R] {
  let first = @Effect.first_success_of([f1(-1), f1(5)])
  let raced = @Effect.race_all_first([first, @Effect.succeed(10)])
  @Effect.uninterruptible_mask(fn(restore) {
    let n_eff : @Effect.Effect[Int32, E1, R] = restore.apply(raced)
    let s_eff : @Effect.Effect[String, E1, R] = restore.apply(
      db().map(fn(d) { "\{d.n}" }),
    )
    @Effect.interruptible_mask(fn(inner) {
      inner.apply(n_eff).flat_map(fn(n) { s_eff.map(fn(s) { n + s.length() }) })
    })
  })
}
