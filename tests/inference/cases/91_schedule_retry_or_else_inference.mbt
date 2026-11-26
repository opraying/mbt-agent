// expect: ok

///|
fn[R : HasDb] schedule_retry_or_else_ok(
  x : Int32,
) -> @Effect.Effect[Int32, @Effect.NoError, R] {
  f1(x)
  |> @Schedule.retry_or_else(@Schedule.Schedule::recurs(3), fn(_err, count) {
    db().map(fn(d) { d.n + count })
  })
}

///|
fn[R : HasDb] schedule_retry_or_else_either_ok(
  x : Int32,
) -> @Effect.Effect[Result[Int32, String], E2, R] {
  f1(x)
  |> @Schedule.retry_or_else_either(@Schedule.Schedule::recurs(2), fn(
    _err,
    count,
  ) {
    db().flat_map(fn(d) {
      if count + d.n > 0 {
        @Effect.succeed("fallback-\{count}")
      } else {
        @Effect.fail(A2)
      }
    })
  })
}
