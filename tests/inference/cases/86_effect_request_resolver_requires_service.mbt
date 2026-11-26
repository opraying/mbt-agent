// expect: error 4018 HasDb

///|
fn[R : HasDb] db_batched_resolver() -> @Effect.BatchResolver[
  Int32,
  Int32,
  E1,
  R,
] {
  @Effect.BatchResolver::make_batched(fn(ids) {
    db().map(fn(d) { Array::makei(ids.length(), fn(i) { ids[i] + d.n }) })
  })
}

///|
fn missing_db_for_request() -> @Effect.Effect[Int32, E1, @Effect.NoEnv] {
  let req : @Effect.BatchRequest[Int32, Int32, E1] = @Effect.BatchRequest::make(
    "GetN", 1,
  )
  @Effect.request(req, db_batched_resolver())
}
