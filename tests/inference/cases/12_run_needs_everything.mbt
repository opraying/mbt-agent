// expect: error 4018 NoEnv does not implement trait HasDb
// An effect with open requirements cannot be run.

///|
fn[R : HasDb] needs() -> @Effect.Effect[Int, E1, R] {
  db().map(d => d.n)
}

///|
fn case() -> Int raise {
  needs().run_sync()
}
