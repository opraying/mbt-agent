// expect: error 4018 does not implement trait
// @AiOpenai.model_layer requires @Http.HasHttpClient in RIn; NoEnv cannot pass.

///|
fn[E] case_ai_missing_http(
  model : String,
) -> @Effect.Layer[@Effect.Provided[@Ai.LanguageModel], E, @Effect.NoEnv] {
  @AiOpenai.model_layer(model)
}
