/// - **Overlay**: builder-values — deterministic offline models for agent tests over
/// `@yielded/agent-testing/scripted-model` (`ScriptedModel.layer`, a static class method the
/// generator cannot bind). Turns are MoonBit values; the layer also supplies the provider/model
/// names and in-memory thread history an `@Agent.Agent::run` needs.

///|
/// One tool call inside a scripted turn.
pub struct ScriptedToolCall {
  id : String
  name : String
  params : Json
}

///|
/// Build one call for `ScriptedTurn::ToolBatch`.
pub fn ScriptedToolCall::new(
  id : String,
  name : String,
  params : Json,
) -> ScriptedToolCall {
  { id, name, params, }
}

///|
/// One scripted model invocation.
pub(all) enum ScriptedTurn {
  /// The model streams `text` verbatim, then stops.
  Text(String)
  /// The model answers with `value` serialized as JSON: the form an agent's final output takes.
  Output(Json)
  /// The model calls tool `name` with `params`, then stops for the tool result.
  ToolCall(id~ : String, name~ : String, params~ : Json)
  /// The model calls every tool in one turn, then stops for the results.
  /// Upstream travel-planner phase 1 batches `search_flights`, `search_lodging`,
  /// and `search_activities` this way.
  ToolBatch(Array[ScriptedToolCall])
  /// The stream fails with `description` (surfaces as an `@Ai.AiError`).
  Fail(String)
}

///|
fn ScriptedTurn::to_json(self : ScriptedTurn) -> Json {
  match self {
    Text(text) => { "kind": "text", "text": text }
    Output(value) => { "kind": "text", "text": value.stringify() }
    ToolCall(id~, name~, params~) =>
      { "kind": "tool-call", "id": id, "name": name, "params": params }
    ToolBatch(calls) =>
      {
        "kind": "tool-calls",
        "calls": calls
        .iter()
        .map(fn(call) -> Json {
          { "id": call.id, "name": call.name, "params": call.params }
        })
        .collect(),
      }
    Fail(description) => { "kind": "fail", "description": description }
  }
}

///|
/// Environment of `scripted_layer`: the scripted language model with provider/model names,
/// the `ScriptedModel` inspection service, and the in-memory `@Agent` stores. Phantom.
#warnings("-struct_never_constructed")
pub struct ScriptedAgentEnv {
  language_model : @Effect.Provided[@Ai.LanguageModel]
  provider_name : @Effect.Provided[@Ai.ProviderName]
  model_name : @Effect.Provided[@Ai.ModelName]
  scripted_model : @Effect.Provided[ScriptedModel]
  store : @Effect.Provided[@Agent.Store]
  subagent_reservations : @Effect.Provided[@Agent.SubagentReservations]
  thread_history : @Effect.Provided[@Agent.ThreadHistory]
}

///|
pub impl @Ai.HasLanguageModel for ScriptedAgentEnv with fn language_model_cap(
  self,
) {
  self.language_model
}

///|
pub impl @Ai.HasProviderName for ScriptedAgentEnv with fn provider_name_cap(
  self,
) {
  self.provider_name
}

///|
pub impl @Ai.HasModelName for ScriptedAgentEnv with fn model_name_cap(self) {
  self.model_name
}

///|
pub impl HasScriptedModel for ScriptedAgentEnv with fn scripted_model_cap(self) {
  self.scripted_model
}

///|
pub impl @Agent.HasStore for ScriptedAgentEnv with fn store_cap(self) {
  self.store
}

///|
pub impl @Agent.HasSubagentReservations for ScriptedAgentEnv with fn subagent_reservations_cap(
  self,
) {
  self.subagent_reservations
}

///|
pub impl @Agent.HasThreadHistory for ScriptedAgentEnv with fn thread_history_cap(
  self,
) {
  self.thread_history
}

///|
#module("effect/Layer")
extern "js" fn ffi_scripted_layer_succeed(
  tag : @ffi.Js,
  value : String,
) -> @ffi.Js = "succeed"

///|
#module("effect/Layer")
extern "js" fn ffi_scripted_layer_merge_all_3(
  a : @ffi.Js,
  b : @ffi.Js,
  c : @ffi.Js,
) -> @ffi.Js = "mergeAll"

///|
#module("effect/Layer")
extern "js" fn ffi_scripted_layer_merge_all_4(
  a : @ffi.Js,
  b : @ffi.Js,
  c : @ffi.Js,
  d : @ffi.Js,
) -> @ffi.Js = "mergeAll"

///|
extern "js" fn ffi_scripted_layer_raw(
  turns_json : String,
  provider : String,
  model : String,
  with_memory : Bool,
  layer_succeed : (@ffi.Js, String) -> @ffi.Js,
  layer_merge_all_3 : (@ffi.Js, @ffi.Js, @ffi.Js) -> @ffi.Js,
  layer_merge_all_4 : (@ffi.Js, @ffi.Js, @ffi.Js, @ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (turnsJson, provider, model, withMemory, layerSucceed, layerMergeAll3, layerMergeAll4) => Promise.all([
  #|   import("@yielded/agent-testing/scripted-model"),
  #|   import("@yielded/agent/in-memory"),
  #|   import("effect/ai/Model"),
  #| ]).then(([scripted, memory, Model]) => {
  #|   const usage = {
  #|     inputTokens: { uncached: 0, total: 0, cacheRead: 0, cacheWrite: 0 },
  #|     outputTokens: { total: 0, text: 0, reasoning: 0 },
  #|   };
  #|   const turns = JSON.parse(turnsJson).map((t, i) => {
  #|     const id = "part-" + i;
  #|     if (t.kind === "text") return {
  #|       _tag: "Stream",
  #|       parts: [
  #|         { type: "text-start", id },
  #|         { type: "text-delta", id, delta: t.text },
  #|         { type: "text-end", id },
  #|         { type: "finish", reason: "stop", usage },
  #|       ],
  #|       termination: { _tag: "Complete" },
  #|     };
  #|     if (t.kind === "tool-call") return {
  #|       _tag: "Stream",
  #|       parts: [
  #|         { type: "tool-call", id: t.id, name: t.name, params: t.params },
  #|         { type: "finish", reason: "tool-calls", usage },
  #|       ],
  #|       termination: { _tag: "Complete" },
  #|     };
  #|     if (t.kind === "tool-calls") return {
  #|       _tag: "Stream",
  #|       parts: t.calls.map((c) => ({ type: "tool-call", id: c.id, name: c.name, params: c.params })).concat([
  #|         { type: "finish", reason: "tool-calls", usage },
  #|       ]),
  #|       termination: { _tag: "Complete" },
  #|     };
  #|     return { _tag: "Stream", parts: [], termination: { _tag: "Fail", description: t.description } };
  #|   });
  #|   const l1 = scripted.ScriptedModel.layer(turns);
  #|   const l2 = layerSucceed(Model.ProviderName, provider);
  #|   const l3 = layerSucceed(Model.ModelName, model);
  #|   return withMemory ? layerMergeAll4(l1, l2, l3, memory.layer) : layerMergeAll3(l1, l2, l3);
  #| })

///|
fn ffi_scripted_layer(
  turns_json : String,
  provider : String,
  model : String,
  with_memory : Bool,
) -> @ffi.Js {
  ffi_scripted_layer_raw(
    turns_json,
    provider,
    model,
    with_memory,
    fn(tag, val) { ffi_scripted_layer_succeed(tag, val) },
    fn(a, b, c) { ffi_scripted_layer_merge_all_3(a, b, c) },
    fn(a, b, c, d) { ffi_scripted_layer_merge_all_4(a, b, c, d) },
  )
}

///|
/// A deterministic model that answers successive calls with `turns`, plus everything else an
/// `@Agent.Agent::run` needs offline (provider/model names, in-memory thread history).
///
/// ```mbt nocheck
/// let env = @AgentTesting.scripted_layer([Output(Json::string("Hello, Ada!"))])
///
/// let result = @Async.wait(greeter.run("Ada").provide_layer(env))
/// ```
///
/// - **Upstream**: `@yielded/agent-testing/scripted-model.ScriptedModel.layer`
pub fn[E, RIn] scripted_layer(
  turns : ArrayView[ScriptedTurn],
  provider~ : String = "scripted",
  model~ : String = "scripted-model",
) -> @Effect.Layer[ScriptedAgentEnv, E, RIn] {
  let turns_json = Json::array(
    turns.iter().map(ScriptedTurn::to_json).collect(),
  ).stringify()
  @Effect.Layer::unsafe_from_promise(fn() {
    ffi_scripted_layer(turns_json, provider, model, true)
  })
}

///|
/// Environment of `scripted_model_layer`: the scripted language model with provider/model
/// names and the `ScriptedModel` inspection service, without thread stores. Phantom.
#warnings("-struct_never_constructed")
pub struct ScriptedModelEnv {
  language_model : @Effect.Provided[@Ai.LanguageModel]
  provider_name : @Effect.Provided[@Ai.ProviderName]
  model_name : @Effect.Provided[@Ai.ModelName]
  scripted_model : @Effect.Provided[ScriptedModel]
}

///|
pub impl @Ai.HasLanguageModel for ScriptedModelEnv with fn language_model_cap(
  self,
) {
  self.language_model
}

///|
pub impl @Ai.HasProviderName for ScriptedModelEnv with fn provider_name_cap(
  self,
) {
  self.provider_name
}

///|
pub impl @Ai.HasModelName for ScriptedModelEnv with fn model_name_cap(self) {
  self.model_name
}

///|
pub impl HasScriptedModel for ScriptedModelEnv with fn scripted_model_cap(self) {
  self.scripted_model
}

///|
/// The scripted model alone (no thread stores): the `model~` for `@Agent.Agent::register` on a
/// durable host, which brings its own storage. Durable hosts build the model once per attempt,
/// so each attempt replays `turns` from the first.
///
/// ```mbt nocheck
/// let reg = greeter.register(
///   model=@AgentTesting.scripted_model_layer([Output(Json::string("Hi"))]),
/// )
/// ```
///
/// - **Upstream**: `@yielded/agent-testing/scripted-model.ScriptedModel.layer`
pub fn[E, RIn] scripted_model_layer(
  turns : ArrayView[ScriptedTurn],
  provider~ : String = "scripted",
  model~ : String = "scripted-model",
) -> @Effect.Layer[ScriptedModelEnv, E, RIn] {
  let turns_json = Json::array(
    turns.iter().map(ScriptedTurn::to_json).collect(),
  ).stringify()
  @Effect.Layer::unsafe_from_promise(fn() {
    ffi_scripted_layer(turns_json, provider, model, false)
  })
}

///|
extern "js" fn ffi_scripted_remaining(model : ScriptedModel) -> @ffi.Js =
  #| (m) => m.remaining

///|
extern "js" fn ffi_scripted_assert_exhausted(model : ScriptedModel) -> @ffi.Js =
  #| (m) => m.assertExhausted

///|
/// Number of scripted turns not consumed yet.
///
/// - **Upstream**: `@yielded/agent-testing/scripted-model.ScriptedModel.remaining`
pub fn[E, R] ScriptedModel::remaining(
  self : ScriptedModel,
) -> @Effect.Effect[Int32, E, R] {
  let raw : @Effect.Effect[Double, E, R] = @Effect.unsafe_from_js(
    ffi_scripted_remaining(self),
  )
  raw.map(fn(n) { n.to_int() })
}

///|
/// Fail with `@Ai.AiError` when scripted turns remain.
///
/// - **Upstream**: `@yielded/agent-testing/scripted-model.ScriptedModel.assertExhausted`
pub fn[R] ScriptedModel::assert_exhausted(
  self : ScriptedModel,
) -> @Effect.Effect[Unit, @Ai.AiError, R] {
  @Effect.Effect::decode_error_raw(
    @Effect.unsafe_from_js(ffi_scripted_assert_exhausted(self)),
    @Ai.AiError::from_raw,
  )
}

///|
/// `ScriptedAgentEnv` plus toolkit handlers: the environment a `@Agent.ToolAgent::run` needs.
/// Phantom.
#warnings("-struct_never_constructed")
pub struct ScriptedToolEnv {
  env : ScriptedAgentEnv
  tools : @Effect.Provided[@Ai.ToolHandlers]
}

///|
pub impl @Ai.HasLanguageModel for ScriptedToolEnv with fn language_model_cap(
  self,
) {
  self.env.language_model
}

///|
pub impl @Ai.HasProviderName for ScriptedToolEnv with fn provider_name_cap(self) {
  self.env.provider_name
}

///|
pub impl @Ai.HasModelName for ScriptedToolEnv with fn model_name_cap(self) {
  self.env.model_name
}

///|
pub impl HasScriptedModel for ScriptedToolEnv with fn scripted_model_cap(self) {
  self.env.scripted_model
}

///|
pub impl @Agent.HasStore for ScriptedToolEnv with fn store_cap(self) {
  self.env.store
}

///|
pub impl @Agent.HasSubagentReservations for ScriptedToolEnv with fn subagent_reservations_cap(
  self,
) {
  self.env.subagent_reservations
}

///|
pub impl @Agent.HasThreadHistory for ScriptedToolEnv with fn thread_history_cap(
  self,
) {
  self.env.thread_history
}

///|
pub impl @Ai.HasToolHandlers for ScriptedToolEnv with fn tool_handlers_cap(self) {
  self.tools
}

///|
/// `scripted_layer` plus the toolkit `handlers` (`@Ai.Toolkit::to_layer`), which may themselves
/// use the scripted environment.
///
/// ```mbt nocheck
/// let env = @AgentTesting.scripted_tool_layer(
///   [
///     ToolCall(id="c1", name="add", params={ "a": 2, "b": 3 }),
///     Output(Json::number(5.0)),
///   ],
///   handlers=toolkit.to_layer([
///     add_tool.handler(fn(i) { @Effect.succeed(i.a + i.b) }),
///   ]),
/// )
/// ```
///
/// - **Extension**: `Layer::provide_merge` of the handlers over `scripted_layer`.
pub fn[E, RIn] scripted_tool_layer(
  turns : ArrayView[ScriptedTurn],
  handlers~ : @Effect.Layer[
    @Effect.Provided[@Ai.ToolHandlers],
    E,
    ScriptedAgentEnv,
  ],
  provider~ : String = "scripted",
  model~ : String = "scripted-model",
) -> @Effect.Layer[ScriptedToolEnv, E, RIn] {
  @Effect.Layer::provide_merge(
    handlers,
    scripted_layer(turns, provider~, model~),
    fn(tools, env) { { env, tools, } },
  )
}
