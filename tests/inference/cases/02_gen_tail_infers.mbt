// expect: ok
// A gen block in tail position takes E and R from the signature; lets inside it are inferred.

///|
fn[R : HasDb + HasLog] case(x : Int) -> @Effect.Effect[Int, E1, R] {
  @Effect.gen(g => {
    g.bind(log("hi"))
    let a = f1(x)
    let b = a.flat_map(n => db().map(d => d.n + n))
    g.bind(b) * 2
  })
}
