// expect: ok

///|
fn[R : HasLog] stream_callback_with_env() -> @Stream.Stream[String, E1, R] {
  @Stream.Stream::callback(
    fn(queue) {
      @Effect.gen(g => {
        log("emit").bind(g)
        ignore(queue.offer("a").bind(g))
        ignore(queue.offer_all(["b", "c"]).bind(g))
        ignore(queue.fail(A1).bind(g))
      })
    },
    buffer_size=16,
    strategy=@Effect.BackpressureStrategy::Sliding,
  )
}

///|
fn[R0] stream_callback_scoped_discharges_scope() -> @Stream.Stream[
  Int32,
  @Effect.NoError,
  R0,
] {
  @Stream.Stream::callback_scoped(
    fn(queue) {
      @Effect.gen(g => {
        @Effect.add_finalizer(@Effect.succeed(())).bind(g)
        ignore(queue.offer(1).bind(g))
        queue.end().bind(g)
      })
    },
    buffer_size=8,
    strategy=@Effect.BackpressureStrategy::Dropping,
  )
}
