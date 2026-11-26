// expect: ok

///|
fn[R] stream_iter_buffer_flatten(
  iter : Iter[Int32],
) -> @Stream.Stream[Int32, @Effect.NoError, R] {
  let outer : @Stream.Stream[
    @Stream.Stream[Int32, @Effect.NoError, R],
    @Effect.NoError,
    R,
  ] = @Stream.Stream::from_iterator_succeed(iter, max_chunk_size=4)
    .buffer(16, strategy=@Effect.BackpressureStrategy::Suspend)
    .buffer_unbounded()
    .map(fn(n) { @Stream.Stream::from_array([n, n * 2]) })
  outer.flatten(concurrency=@Effect.Concurrency::Bounded(2), buffer_size=8)
}
