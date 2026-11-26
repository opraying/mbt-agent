// expect: ok
// Fluent `HttpApi.Endpoint` builders refine `Params`, `Query`, `Payload`, and `Err` one slot at a time without call-site type annotations or unconstrained encoding variables.

///|
struct Lookup {
  id : String
}

///|
fn[R : @Http.HasHttpClient] case(
  api : @HttpApi.HttpApi,
) -> @Effect.Effect[Int32, Error, R] {
  let lookup_schema = @Schema.struct1(
    fn(id) -> Lookup { { id, } },
    @Schema.field("id", @Schema.string(), fn(x) { x.id }),
  )
  let ep = @HttpApi.Endpoint::get("byId", "/items/:id", success=@Schema.int()).with_params(
    lookup_schema,
  )
  @Effect.gen(g => {
    let client = g.bind(@HttpApi.ApiClient::make(api))
    g.bind(client.call("items", ep, params={ id: "7", }))
  })
}
