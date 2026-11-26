// expect: ok

///|
fn graphql_handler_infers() -> @GraphQL.HandlerEntry {
  let op = @GraphQL.query(
    "GetUser",
    document="query GetUser($id: Int!) { user(id: $id) }",
    variables=@Schema.int(),
    result=@Schema.string(),
  )
  op.handler(id => @Effect.succeed("user-\{id}"))
}
