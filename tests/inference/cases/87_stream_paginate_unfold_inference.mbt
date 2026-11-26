// expect: ok

///|
fn[R : HasDb] stream_paginate_and_unfold() -> @Stream.Stream[Int32, E1, R] {
  let s1 : @Stream.Stream[Int32, E1, R] = @Stream.Stream::paginate(0, fn(n) {
    db().map(fn(d) {
      let next : Int32? = if n < 3 { Some(n + 1) } else { None }
      (n + d.n, next)
    })
  })
  let s2 : @Stream.Stream[Int32, E1, R] = @Stream.Stream::paginate_pages(
    0,
    fn(n) {
      let next : Int32? = if n < 2 { Some(n + 1) } else { None }
      @Effect.succeed(([n, n + 10], next))
    },
  )
  let s3 : @Stream.Stream[Int32, E1, R] = @Stream.Stream::unfold_pure(1, fn(n) {
    if n < 3 {
      Some((n, n + 1))
    } else {
      None
    }
  })
  let s4 : @Stream.Stream[Int32, E1, R] = @Stream.Stream::unfold_effect(
    1,
    fn(n) {
      if n < 3 {
        @Effect.succeed(Some((n, n + 1)))
      } else {
        @Effect.succeed(None)
      }
    },
  )
  s1.concat(s2).concat(s3).concat(s4)
}
