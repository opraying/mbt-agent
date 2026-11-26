// expect: ok

///|
fn[R : HasDb] make_user_resolver() -> @Effect.BatchResolver[
  Int32,
  String,
  E1,
  R,
] {
  @Effect.BatchResolver::make(fn(entries) {
    db().map(fn(d) {
      for entry in entries {
        let id = entry.request()
        if id > 0 {
          entry.succeed("u-\{id}-\{d.n}")
        } else {
          entry.fail(A1)
        }
      }
    })
  })
  .batch_n(16)
  .set_delay(5)
  .with_span("users")
}

///|
fn[R : HasDb] run_batched_user_request(
  id : Int32,
) -> @Effect.Effect[String, E1, R] {
  @Effect.gen(g => {
    let resolver = make_user_resolver()
      .with_cache(capacity=64, strategy=@Effect.CacheStrategy::Lru)
      .bind(g)
    let req : @Effect.BatchRequest[Int32, String, E1] = @Effect.BatchRequest::make(
      "GetUser", id,
    )
    @Effect.request(req, resolver).bind(g)
  })
}
