// expect: ok
// bind_map adapts a foreign error inline; catch_some recovers part of the failures and keeps E.

///|
fn[R] case() -> @Effect.Effect[String, E1, R] {
  @Effect.gen(g => {
    let a = g.bind(
      f1(1).catch_some(e => {
        match e {
          A1 => Some(@Effect.succeed(0))
        }
      }),
    )
    let b = g.bind_map(f2(1), _ => A1)
    b + a.to_string()
  })
}
