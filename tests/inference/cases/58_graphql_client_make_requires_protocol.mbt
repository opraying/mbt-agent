// expect: error 4018 HasGraphQLProtocol

///|
fn missing_graphql_protocol() -> @Effect.Effect[
  @GraphQL.GraphQLClient,
  E1,
  @Effect.NoEnv,
] {
  @GraphQL.GraphQLClient::make(@GraphQL.GraphQLGroup::empty())
}
