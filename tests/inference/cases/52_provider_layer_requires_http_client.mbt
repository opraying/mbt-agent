// expect: error 4018 NoEnv does not implement trait @opraying/effect/Http.HasHttpClient
// OTLP JSON telemetry layer (`@Observe.otlp_json_layer`) requires `@Http.HasHttpClient` in `RIn`.

///|
fn case() -> @Effect.Layer[
  @Effect.Provided[@Observe.Flusher],
  @Effect.NoError,
  @Effect.NoEnv,
] {
  @Observe.otlp_json_layer(base_url="https://otel.example.test")
}
