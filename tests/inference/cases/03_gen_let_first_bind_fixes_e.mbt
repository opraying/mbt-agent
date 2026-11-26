// expect: ok
// A gen block bound to `let`: the first bind of an effect with a concrete E fixes the E of the block.

///|
fn[R : HasLog] case(x : Int) -> @Effect.Effect[Int, E1, R] {
  let c = @Effect.gen(g => {
    let n = g.bind(f1(x)) * 2
    g.bind(log("hi"))
    n
  })
  c.map(n => n + 1)
}
