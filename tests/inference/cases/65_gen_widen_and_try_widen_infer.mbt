// expect: ok

///|
fn sync_step(n : Int32) -> String raise E1 {
  if n > 0 {
    "ok"
  } else {
    raise A1
  }
}

///|
fn widened_gen() -> @Effect.Effect[String, Error, @Effect.NoEnv] {
  @Effect.gen(g => {
    let n = g.widen(f1(1))
    let prefix = g.widen(f2(n))
    let suffix = g.try_widen(() => sync_step(n))
    "\{prefix}:\{suffix}"
  })
}
