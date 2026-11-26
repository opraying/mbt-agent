// expect: ok

///|
fn[R] sum_positive(
  s : @Stream.Stream[Int32, E1, R],
) -> @Effect.Effect[Int32, E1, R] {
  s.filter(n => n > 0).run(@Stream.Sink::fold(0, fn(acc, x) { acc + x }))
}
