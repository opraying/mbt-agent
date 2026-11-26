// expect: ok
// A `Schema[T, Enc]` has no services: `decode` is polymorphic in `R`, so it binds inside a block with requirements; the SchemaError is adapted to the block's E by `bind_map`.

///|
fn[R : HasLog] case(text : String) -> @Effect.Effect[Int32, E1, R] {
  @Effect.gen(g => {
    g.bind(log("decoding"))
    let n = g.bind_map(@Schema.from_json_string(@Schema.int()).decode(text), _ => {
      A1
    })
    n + 1
  })
}
