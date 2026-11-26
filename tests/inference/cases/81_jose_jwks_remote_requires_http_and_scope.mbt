// expect: error 4018 HasHttpClient

///|
fn missing_http_for_jwks_remote(
  opts : @Jose.RemoteOptions,
) -> @Effect.Effect[
  @Jose.JwksMakeRemoteResult,
  @Effect.NoError,
  @Effect.Provided[@Effect.Scope],
] {
  @Jose.jwks_make_remote(opts)
}
