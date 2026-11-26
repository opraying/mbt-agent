// expect: ok
// @AiOpenai.model_layer requires @Http.HasHttpClient and discharges @Ai.HasLanguageModel.

///|
fn[A, E] case_ai_openai(
  prog : @Effect.Effect[A, E, @Effect.Provided[@Ai.LanguageModel]],
  http_layer : @Effect.Layer[
    @Effect.Provided[@Http.HttpClient],
    E,
    @Effect.NoEnv,
  ],
) -> @Effect.Effect[A, E, @Effect.NoEnv] {
  let model_layer : @Effect.Layer[
    @Effect.Provided[@Ai.LanguageModel],
    E,
    @Effect.NoEnv,
  ] = @AiOpenai.model_layer("gpt-4o-mini").provide(http_layer)
  prog.provide_layer(model_layer)
}
