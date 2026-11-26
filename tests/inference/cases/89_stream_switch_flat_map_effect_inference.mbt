// expect: ok

///|
fn[R : HasDb] stream_switch_flat_map_effect(
  s : @Stream.Stream[Int32, E1, R],
) -> @Stream.Stream[String, E1, R] {
  s
  .switch_map(
    fn(n) { @Stream.Stream::from_array([n, n + 1]) },
    concurrency=@Effect.Concurrency::Bounded(2),
    buffer_size=8,
  )
  .flat_map_with(
    fn(n) { @Stream.Stream::from_array([n]) },
    concurrency=@Effect.Concurrency::Unbounded,
    buffer_size=4,
  )
  .map_effect_with(
    fn(n, i) { db().map(fn(d) { "\{i}:\{n + d.n}" }) },
    concurrency=@Effect.Concurrency::Bounded(4),
    unordered=true,
  )
}
