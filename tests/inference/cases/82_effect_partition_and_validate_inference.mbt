// expect: ok

///|
fn[R : HasDb] effect_partition_and_validate(
  xs : Array[Int32],
) -> @Effect.Effect[(Array[String], Array[E1]), @Effect.NoError, R] {
  @Effect.partition(
    xs,
    fn(n, i) {
      db().flat_map(fn(d) {
        if n + i > d.n {
          @Effect.succeed("ok-\{n}")
        } else {
          @Effect.fail(A1)
        }
      })
    },
    concurrency=@Effect.Concurrency::Bounded(2),
  )
}

///|
fn[R : HasDb] effect_validate_acc(
  xs : Array[Int32],
) -> @Effect.Effect[Array[Int32], Array[E1], R] {
  @Effect.validate(
    xs,
    fn(n, i) {
      db().flat_map(fn(d) {
        if n > 0 {
          @Effect.succeed(n + i + d.n)
        } else {
          @Effect.fail(A1)
        }
      })
    },
    concurrency=@Effect.Concurrency::Unbounded,
  )
}

///|
fn[R] effect_validate_discard_ok(
  xs : Array[Int32],
) -> @Effect.Effect[Unit, Array[E1], R] {
  @Effect.validate_discard(xs, fn(n, _i) {
    if n > 0 {
      @Effect.succeed(n)
    } else {
      @Effect.fail(A1)
    }
  })
}
