// expect: error 4018 NoEnv does not implement trait @opraying/effect/Effect.HasScope
// `Stream::to_pull` keeps the stream open in the surrounding Scope: pulling without `scoped` is a compile error.

///|
fn case() -> Int32 raise {
  let s : @Stream.Stream[Int32, E1, @Effect.NoEnv] = @Stream.Stream::from_array([
      1, 2,
    ],
  )
  let total : @Effect.Effect[Int32, E1, @Effect.NoEnv] = @Effect.gen(g => {
    let pull = g.bind(s.to_pull())
    let mut sum = 0
    while g.bind(pull) is Some(chunk) {
      sum += chunk.length()
    }
    sum
  })
  total.run_sync()
}
