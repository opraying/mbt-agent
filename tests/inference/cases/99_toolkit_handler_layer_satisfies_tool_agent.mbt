// expect: ok
// import: Agent

///|
fn[R : @Ai.HasToolHandlers] needs_tool_handlers() -> @Effect.Effect[
  Unit,
  Error,
  R,
] {
  let _proof : (R) -> @Effect.Provided[@Ai.ToolHandlers] = @Ai.HasToolHandlers::tool_handlers_cap
  @Effect.succeed(())
}

///|
/// A generated toolkit-handlers layer (upstream `Layer<HandlersFor<..>>`) provides
/// `@Ai.ToolHandlers`: the bound `ToolAgent::run` and `generate_text_with_tools` need.
fn handlers_from_generated_layer() -> @Effect.Effect[Unit, Error, @Effect.NoEnv] {
  needs_tool_handlers().provide_layer(@Agent.context_tools_layer())
}
