// expect: ok
// Schedule is contravariant in its input in TypeScript and invariant here; constructors are polymorphic in `In`, so they fit any failure type, and the predicate closure gets its parameter type from the effect being retried. Cross-package operations are pipeline functions.

///|
fn[R] case() -> @Effect.Effect[Int32, E1, R] {
  f1(1)
  |> @Schedule.retry(
    @Schedule.Schedule::recurs(3).both(@Schedule.Schedule::exponential(10)),
  )
  |> @Schedule.retry(@Schedule.Schedule::recurs(3).while_input(e => e is A1))
}
