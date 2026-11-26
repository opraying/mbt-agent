// expect: ok

///|
fn[R : HasDb] effect_collections(
  xs : Array[Int32],
) -> @Effect.Effect[
  (Int32, Int32?, Array[Int32], Array[String], Array[Int32]),
  E1,
  R,
] {
  @Effect.gen(g => {
    let sum = @Effect.reduce(xs, 0, fn(acc, x, i) {
      db().map(fn(d) { acc + x + i + d.n })
    }).bind(g)
    let first = @Effect.find_first(xs, fn(x, i) { @Effect.succeed(x > i) }).bind(
      g,
    )
    let kept = @Effect.filter(
      xs,
      fn(x, _i) { @Effect.succeed(x > 0) },
      concurrency=@Effect.Concurrency::Bounded(2),
    ).bind(g)
    let mapped = @Effect.filter_map(
      xs,
      fn(x) {
        if x > 0 {
          @Effect.succeed(Some("\{x}"))
        } else {
          @Effect.succeed(None)
        }
      },
      concurrency=@Effect.Concurrency::Inherit,
    ).bind(g)
    let mapped_sync = @Effect.filter_map_sync(xs, fn(x) {
      if x > 0 {
        Some(x * 2)
      } else {
        None
      }
    }).bind(g)
    (sum, first, kept, mapped, mapped_sync)
  })
}
