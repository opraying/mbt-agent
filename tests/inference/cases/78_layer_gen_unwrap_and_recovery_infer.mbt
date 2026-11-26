// expect: ok
// Layer::gen, Layer::unwrap, Layer::catch_, Layer::fresh, and @Schedule.retry_layer discharge RIn cleanly.

///|
impl HasDb for @Effect.Provided[Db] with fn db_cap(self) {
  self
}

///|
fn case_layer_gen_and_recovery(
  _flag : Bool,
) -> @Effect.Effect[Int32, E1, @Effect.NoEnv] {
  let db_layer : @Effect.Layer[@Effect.Provided[Db], E1, @Effect.NoEnv] = @Effect.Layer::gen(g => {
        let x = f1(5).bind(g)
        { n: x, }
      },
    )
    .catch_(_ => @Effect.Layer::succeed({ n: 0, }))
    .fresh()
  let dyn_layer : @Effect.Layer[@Effect.Provided[Db], E1, @Effect.NoEnv] = @Effect.Layer::unwrap(
    @Effect.succeed(db_layer),
  )
  let retried = dyn_layer
    |> @Schedule.retry_layer(@Schedule.Schedule::recurs(2))
  db().map(d => d.n).provide_layer(retried)
}
