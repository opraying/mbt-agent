// expect: error 4018 LmOnly does not implement trait @opraying/effect/Ai.HasToolHandlers
// `Ai.generate_text_with_tools` requires both `HasLanguageModel` and `HasToolHandlers` in `R`: providing only the model fails to compile.

///|
struct LmOnly {
  lm : @Effect.Provided[@Ai.LanguageModel]
}

///|
impl @Ai.HasLanguageModel for LmOnly with fn language_model_cap(self) {
  self.lm
}

///|
fn case(tk : @Ai.Toolkit) -> @Effect.Effect[@Ai.TextResponse, Error, LmOnly] {
  @Ai.generate_text_with_tools(@Ai.Prompt::from_text("hi"), toolkit=tk)
}
