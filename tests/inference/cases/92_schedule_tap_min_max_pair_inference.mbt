// expect: ok

///|
fn[R : HasLog] schedule_tap_min_max_pairs() -> (
  @Schedule.Schedule[Int32, E1, E1, R],
  @Schedule.Schedule[@Schedule.Duration, E1, E1, R],
  @Schedule.Schedule[@Schedule.Duration, E1, E1, R],
  @Schedule.Schedule[(Int32, String), E1, E1, R],
  @Schedule.Schedule[(Int32?, String?), E1, E1, R],
) {
  let base : @Schedule.Schedule[Int32, E1, E1, R] = @Schedule.Schedule::recurs(
      3,
    )
    .tap(fn(m) { log("attempt=\{m.attempt},out=\{m.output}") })
    .tap_input_output(fn(_in, out) { log("out=\{out}") })
  let s_min = @Schedule.Schedule::min([base, @Schedule.Schedule::recurs(5)])
  let s_max = @Schedule.Schedule::max([base, @Schedule.Schedule::recurs(2)])
  let s_both = base.both_pair(
    @Schedule.Schedule::recurs(4).map(fn(i) { "n\{i}" }),
  )
  let s_either = base.either_pair(
    @Schedule.Schedule::recurs(4).map(fn(i) { "n\{i}" }),
  )
  (base, s_min, s_max, s_both, s_either)
}
