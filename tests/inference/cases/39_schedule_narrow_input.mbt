// expect: ok
// A schedule written for the open `Error` is used for E1 through `narrow_input` (the one explicit contravariance cast).

///|
fn[E, R] any_error() -> @Schedule.Schedule[Int32, Error, E, R] {
  @Schedule.Schedule::recurs(3).while_input(fn(e : Error) { !(e is A2) })
}

///|
fn[R] case() -> @Effect.Effect[Int32, E1, R] {
  f1(1) |> @Schedule.retry(any_error().narrow_input())
}
