// expect: error 4018 HasThreadHistory
// import: Agent

///|
fn greeter() -> @Agent.Agent[String, String] {
  @Agent.Agent::new(
    "greeter",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Greet.",
  )
}

///|
struct ModelOnly {
  lm : @Effect.Provided[@Ai.LanguageModel]
  provider : @Effect.Provided[@Ai.ProviderName]
  model : @Effect.Provided[@Ai.ModelName]
}

///|
impl @Ai.HasLanguageModel for ModelOnly with language_model_cap(self) { self.lm }

///|
impl @Ai.HasProviderName for ModelOnly with provider_name_cap(self) { self.provider }

///|
impl @Ai.HasModelName for ModelOnly with model_name_cap(self) { self.model }

///|
fn run_without_history() -> @Effect.Effect[@Agent.RunResult[String], Error, ModelOnly] {
  greeter().run("Ada")
}
