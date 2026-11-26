// expect: error 4018 does not implement trait
// Layer::unwrap needing HasDb cannot satisfy a NoEnv provide_layer without supplying Db.

///|
fn case_layer_unwrap_missing_env() -> Int32 {
  let l : @Effect.Layer[@Effect.Provided[Log], E1, @Effect.NoEnv] = @Effect.Layer::unwrap(
    @Effect.gen(g => {
      let d = db().bind(g)
      @Effect.Layer::succeed({ lines: [d.n.to_string()], })
    }),
  )
  log("hi").provide_layer(l).run_sync() catch {
    _ => -1
  }
}
