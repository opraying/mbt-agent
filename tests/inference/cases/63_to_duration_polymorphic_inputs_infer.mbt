// expect: ok

///|
fn[R] sleep_and_timeout_polymorphic_durations() -> @Effect.Effect[Int32?, E1, R] {
  @Effect.gen(g => {
    g.bind(@Effect.sleep(50))
    g.bind(@Effect.sleep(@Effect.seconds(2)))
    g.bind(@Effect.sleep("250 millis"))
    g.bind(f1(1))
  })
  |> @Effect.timeout("1 second")
}
