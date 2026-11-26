// expect: error 4014 Mismatch
// LIMIT: a `let`-bound schedule is fixed at the first input type it meets; a policy shared between error types must be a function.

///|
fn[R] g2() -> @Effect.Effect[String, E2, R] {
  f2(1)
}

///|
fn[R] case() -> @Effect.Effect[Int32, E1, R] {
  let policy = @Schedule.Schedule::recurs(3)
  let a = f1(1) |> @Schedule.retry(policy)
  let _b : @Effect.Effect[String, E2, R] = g2() |> @Schedule.retry(policy)
  a
}
