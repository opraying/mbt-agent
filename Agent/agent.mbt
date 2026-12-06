/// - **Overlay**: builder-values — typed agent definitions and runs over `@yielded/agent`
/// (`Agent.make`, `AgentRuntime.run`). The generated `make` / `runtime_run` take opaque option
/// handles that MoonBit cannot build; these take MoonBit values and `@Schema` schemas, and type the
/// run's environment and failures.

///|
/// An agent definition reading `In` and producing `Out`, with no application tools
/// (upstream `Agent.Definition` from `Agent.make` with an empty toolkit). `definition()`
/// gives the untyped `Definition` the generated APIs (registration, durable hosts) take.
///
/// - **Upstream**: `@yielded/agent/agent.Definition`
#external
pub type Agent[In, Out]

///|
/// An agent definition whose toolkit has application tools: running it also needs the tool
/// handlers (`@Ai.Toolkit::to_layer`) in the environment.
///
/// - **Upstream**: `@yielded/agent/agent.Definition`
#external
pub type ToolAgent[In, Out]

///|
/// The outcome of one agent run (upstream `AgentResult<Output>`).
pub struct RunResult[Out] {
  output : Out
  thread_id : String
  run_id : String
  turns : Int32
  finish_reason : String
  usage : RunUsage
}

///|
/// Model usage accumulated by one run (upstream `RunPolicyUsage`).
#derive(Eq, Debug)
pub(all) struct RunUsage {
  model_calls : Int32
  input_tokens : Int32
  output_tokens : Int32
  cost_microusd : Int64
}

///|
#module("@yielded/agent/agent")
extern "js" fn ffi_def_make(id : String, options : @ffi.Js) -> @ffi.Js = "make"

///|
#module("@yielded/agent/agent-runtime")
extern "js" fn ffi_def_run(
  agent : @ffi.Js,
  input : @ffi.Js,
  options : @ffi.Js,
) -> @ffi.Js = "run"

///|
#module("effect/Schema")
extern "js" fn ffi_def_encode_unknown_effect(schema : @ffi.Js) -> @ffi.Js = "encodeUnknownEffect"

///|
extern "js" fn ffi_def_apply1(f : @ffi.Js, a : @ffi.Js) -> @ffi.Js =
  #| (f, a) => f(a)

///|
extern "js" fn ffi_def_undefined() -> @ffi.Js =
  #| () => undefined

///|
extern "js" fn ffi_def_options(
  input : @ffi.Js,
  output : @ffi.Js,
  instructions : String,
  toolkit : @ffi.Js,
  description : @ffi.Js,
) -> @ffi.Js =
  #| (input, output, instructions, toolkit, description) => {
  #|   const o = { input, output, instructions, toolkit };
  #|   if (description !== undefined) o.description = description;
  #|   return o;
  #| }

///|
extern "js" fn ffi_def_run_options(
  thread_id : @ffi.Js,
  turn_allowance : @ffi.Js,
  tool_call_allowance : @ffi.Js,
) -> @ffi.Js =
  #| (threadId, turnAllowance, toolCallAllowance) => {
  #|   const o = {};
  #|   if (threadId !== undefined) o.threadId = threadId;
  #|   if (turnAllowance !== undefined) o.turnAllowance = turnAllowance;
  #|   if (toolCallAllowance !== undefined) o.toolCallAllowance = toolCallAllowance;
  #|   return o;
  #| }

///|
extern "js" fn ffi_def_str(o : @ffi.Js, key : String) -> String =
  #| (o, k) => (o == null || o[k] == null ? "" : String(o[k]))

///|
extern "js" fn ffi_def_num(o : @ffi.Js, key : String) -> @ffi.Js =
  #| (o, k) => (o == null || typeof o[k] !== "number" ? 0 : o[k])

///|
fn ffi_def_double(o : @ffi.Js, key : String) -> Double {
  ffi_def_num(o, key).cast()
}

///|
fn ffi_def_int(o : @ffi.Js, key : String) -> Int32 {
  @ffi.ffi_to_int32(ffi_def_num(o, key))
}

///|
#module("effect/ai/Toolkit")
extern "js" fn ffi_def_empty_toolkit() -> @ffi.Js = "make"

///|
fn opt_js(v : String?) -> @ffi.Js {
  match v {
    Some(s) => @ffi.js(s)
    None => ffi_def_undefined()
  }
}

///|
fn opt_int_js(v : Int32?) -> @ffi.Js {
  match v {
    Some(n) => @ffi.js(n.to_double())
    None => ffi_def_undefined()
  }
}

///|
fn make_definition(
  id : String,
  input : @ffi.Js,
  output : @ffi.Js,
  instructions : String,
  toolkit : @ffi.Js,
  description : String?,
) -> @ffi.Js {
  ffi_def_make(
    id,
    ffi_def_options(input, output, instructions, toolkit, opt_js(description)),
  )
}

///|
/// A tool together with its MoonBit handler. An agent built from `AgentTool`s carries its own
/// handlers, so a tool can never be declared without one, and `run` needs no
/// `@Ai.HasToolHandlers` in the environment.
pub struct AgentTool {
  priv add : (@Ai.Toolkit) -> @Ai.Toolkit
  priv handler : @Ai.ToolHandler
}

///|
/// Pair `tool` with the effect that answers its calls.
///
/// ```mbt nocheck
/// let add = @Agent.AgentTool::new(add_tool, fn(i) { @Effect.succeed(i.a + i.b) })
/// ```
///
/// - **Extension**: `Toolkit::add` + `Tool::handler` fused, so tool and handler cannot drift apart.
pub fn[P, O, E] AgentTool::new(
  tool : @Ai.Tool[P, O, E],
  handle : (P) -> @Effect.Effect[O, E, @Effect.NoEnv],
) -> AgentTool {
  { add: fn(toolkit) { toolkit.add(tool) }, handler: tool.handler(handle), }
}

///|
extern "js" fn ffi_def_attach_handlers(
  def : @ffi.Js,
  layer : @ffi.Js,
) -> @ffi.Js =
  #| (def, layer) => {
  #|   // Definitions may be frozen: keep the handlers beside them, not on them.
  #|   const k = Symbol.for("opraying/agent/handlers");
  #|   (globalThis[k] ??= new WeakMap()).set(def, layer);
  #|   return def;
  #| }

///|
extern "js" fn ffi_def_handlers(def : @ffi.Js) -> @ffi.Js =
  #| (def) => globalThis[Symbol.for("opraying/agent/handlers")]?.get(def)

///|
#module("effect/Stream")
extern "js" fn ffi_def_stream_provide(
  stream : @ffi.Js,
  layer : @ffi.Js,
) -> @ffi.Js = "provide"

///|
fn build_tools(tools : ArrayView[AgentTool]) -> (@Ai.Toolkit, @ffi.Js) {
  let mut toolkit = @Ai.Toolkit::empty()
  for t in tools {
    toolkit = (t.add)(toolkit)
  }
  let layer : @Effect.Layer[
    @Effect.Provided[@Ai.ToolHandlers],
    Error,
    @Effect.NoEnv,
  ] = toolkit.to_layer(tools.iter().map(fn(t) { t.handler }).collect())
  (toolkit, @ffi.js(layer))
}

///|
/// Define an agent: `input` / `output` schemas type what `run` takes and returns. `tools` pairs
/// each tool with its handler (`AgentTool::new`); the agent then provides them to itself.
///
/// ```mbt nocheck
/// let greeter = @Agent.Agent::new(
///   "greeter",
///   input=@Schema.string(),
///   output=@Schema.string(),
///   instructions="Greet the user by name.",
/// )
/// ```
///
/// - **Upstream**: `@yielded/agent/agent.make`
pub fn[In, InEnc, Out, OutEnc] Agent::new(
  id : String,
  input~ : @Schema.Schema[In, InEnc],
  output~ : @Schema.Schema[Out, OutEnc],
  instructions~ : String,
  description? : String,
  tools? : ArrayView[AgentTool],
) -> Agent[In, Out] {
  match tools {
    None | Some([]) =>
      make_definition(
        id,
        @ffi.js(input),
        @ffi.js(output),
        instructions,
        ffi_def_empty_toolkit(),
        description,
      ).cast()
    Some(tools) => {
      let (toolkit, layer) = build_tools(tools)
      ffi_def_attach_handlers(
        make_definition(
          id,
          @ffi.js(input),
          @ffi.js(output),
          instructions,
          @ffi.js(toolkit),
          description,
        ),
        layer,
      ).cast()
    }
  }
}

///|
/// Define an agent with application tools. Its `run` also requires the toolkit's handlers.
///
/// - **Upstream**: `@yielded/agent/agent.make`
pub fn[In, InEnc, Out, OutEnc] ToolAgent::new(
  id : String,
  input~ : @Schema.Schema[In, InEnc],
  output~ : @Schema.Schema[Out, OutEnc],
  instructions~ : String,
  toolkit~ : @Ai.Toolkit,
  description? : String,
) -> ToolAgent[In, Out] {
  make_definition(
    id,
    @ffi.js(input),
    @ffi.js(output),
    instructions,
    @ffi.js(toolkit),
    description,
  ).cast()
}

///|
/// The validated agent id.
///
/// - **Upstream**: `@yielded/agent/agent.Definition.id`
pub fn[In, Out] Agent::id(self : Agent[In, Out]) -> String {
  ffi_def_str(@ffi.js(self), "id")
}

///|
/// The validated agent id.
///
/// - **Upstream**: `@yielded/agent/agent.Definition.id`
pub fn[In, Out] ToolAgent::id(self : ToolAgent[In, Out]) -> String {
  ffi_def_str(@ffi.js(self), "id")
}

///|
/// The untyped upstream definition, for generated APIs that take `Definition`.
///
/// - **Extension**: phantom-type erasure (no runtime cost).
pub fn[In, Out] Agent::definition(self : Agent[In, Out]) -> Definition {
  @ffi.js(self).cast()
}

///|
/// The untyped upstream definition, for generated APIs that take `Definition`.
///
/// - **Extension**: phantom-type erasure (no runtime cost).
pub fn[In, Out] ToolAgent::definition(self : ToolAgent[In, Out]) -> Definition {
  @ffi.js(self).cast()
}

///|
fn decode_run_usage(u : @ffi.Js) -> RunUsage {
  {
    model_calls: ffi_def_int(u, "modelCalls"),
    input_tokens: ffi_def_int(u, "inputTokens"),
    output_tokens: ffi_def_int(u, "outputTokens"),
    cost_microusd: ffi_def_double(u, "costMicrousd").to_int64(),
  }
}

///|
fn[Out] decode_run_result(r : @ffi.Js) -> RunResult[Out] {
  {
    output: @ffi.ffi_get(r, "output").cast(),
    thread_id: ffi_def_str(r, "threadId"),
    run_id: ffi_def_str(r, "runId"),
    turns: ffi_def_int(r, "turns"),
    finish_reason: ffi_def_str(r, "finishReason"),
    usage: decode_run_usage(@ffi.ffi_get(r, "usage")),
  }
}

///|
/// Failures `AgentRuntime.run` declares (`AgentRuntimeFailure`), decoded into their suberrors.
fn decode_run_failure(raw : @Effect.RawError) -> Error? {
  let e : Error = match raw.tag() {
    "AgentInputError" => AgentInputError::from_raw(raw)
    "AgentInputDecodeError" => AgentInputDecodeError::from_raw(raw)
    "AgentOutputError" => AgentOutputError::from_raw(raw)
    "AgentPolicyError" => AgentPolicyError::from_raw(raw)
    "ContextBudgetError" => ContextBudgetError::from_raw(raw)
    "ContextOverflowError" => ContextOverflowError::from_raw(raw)
    "CompactionError" => CompactionError::from_raw(raw)
    "AgentToolAuthorizationCheckError" =>
      AgentToolAuthorizationCheckError::from_raw(raw)
    "ModelProtocolError" => ModelProtocolError::from_raw(raw)
    "AgentPersistenceCapacityError" =>
      AgentPersistenceCapacityError::from_raw(raw)
    "AgentApprovalDenied" => AgentApprovalDenied::from_raw(raw)
    "AgentChildPending" => AgentChildPending::from_raw(raw)
    "AiError" => @Ai.AiError::from_raw(raw)
    _ => return None
  }
  Some(e)
}

///|
fn[In, Out, R] run_agent(
  agent : @ffi.Js,
  input : In,
  thread_id : String?,
  turn_allowance : Int32?,
  tool_call_allowance : Int32?,
) -> @Effect.Effect[RunResult[Out], Error, R] {
  let encode = ffi_def_encode_unknown_effect(@ffi.ffi_get(agent, "input"))
  let options = ffi_def_run_options(
    opt_js(thread_id),
    opt_int_js(turn_allowance),
    opt_int_js(tool_call_allowance),
  )
  let raw = @ffi.ffi_flat_map(ffi_def_apply1(encode, @ffi.js(input)), fn(
    encoded,
  ) {
    ffi_def_run(agent, encoded, options)
  })
  let handlers = ffi_def_handlers(agent)
  let raw = if @ffi.ffi_is_nullish(handlers) {
    raw
  } else {
    @ffi.ffi_provide_layer(raw, handlers)
  }
  let run : @Effect.Effect[@ffi.Js, Error, R] = @Effect.Effect::decode_error_or_upstream_raw(
    @Effect.unsafe_from_js(raw),
    decode_run_failure,
  )
  run.map(decode_run_result)
}

///|
/// Run the agent once on `input`. The environment must supply a language model with its
/// provider/model names (a provider layer or `@AgentTesting.scripted_layer`) and a
/// `ThreadHistory` (`in_memory_layer` or a storage layer). Failures arrive as the
/// `AgentRuntimeFailure` suberrors (`AgentOutputError`, `ModelProtocolError`, `@Ai.AiError`, …).
///
/// - **Upstream**: `@yielded/agent/agent-runtime.run`
pub fn[
  In,
  Out,
  R : @Ai.HasLanguageModel + @Ai.HasProviderName + @Ai.HasModelName + HasThreadHistory,
] Agent::run(
  self : Agent[In, Out],
  input : In,
  thread_id? : String,
  turn_allowance? : Int32,
  tool_call_allowance? : Int32,
) -> @Effect.Effect[RunResult[Out], Error, R] {
  // Bounds are type-level proofs: naming each capability keeps them checked and costs nothing.
  let _lm : (R) -> @Effect.Provided[@Ai.LanguageModel] = @Ai.HasLanguageModel::language_model_cap
  let _provider : (R) -> @Effect.Provided[@Ai.ProviderName] = @Ai.HasProviderName::provider_name_cap
  let _model : (R) -> @Effect.Provided[@Ai.ModelName] = @Ai.HasModelName::model_name_cap
  let _history : (R) -> @Effect.Provided[ThreadHistory] = HasThreadHistory::thread_history_cap
  ignore((_lm, _provider, _model, _history))
  run_agent(
    @ffi.js(self),
    input,
    thread_id,
    turn_allowance,
    tool_call_allowance,
  )
}

///|
/// Run a tool-using agent once on `input`; as `Agent::run`, plus the toolkit handlers.
///
/// - **Upstream**: `@yielded/agent/agent-runtime.run`
pub fn[
  In,
  Out,
  R : @Ai.HasLanguageModel + @Ai.HasProviderName + @Ai.HasModelName + @Ai.HasToolHandlers + HasThreadHistory,
] ToolAgent::run(
  self : ToolAgent[In, Out],
  input : In,
  thread_id? : String,
  turn_allowance? : Int32,
  tool_call_allowance? : Int32,
) -> @Effect.Effect[RunResult[Out], Error, R] {
  // Bounds are type-level proofs: naming each capability keeps them checked and costs nothing.
  let _lm : (R) -> @Effect.Provided[@Ai.LanguageModel] = @Ai.HasLanguageModel::language_model_cap
  let _provider : (R) -> @Effect.Provided[@Ai.ProviderName] = @Ai.HasProviderName::provider_name_cap
  let _model : (R) -> @Effect.Provided[@Ai.ModelName] = @Ai.HasModelName::model_name_cap
  let _history : (R) -> @Effect.Provided[ThreadHistory] = HasThreadHistory::thread_history_cap
  ignore((_lm, _provider, _model, _history))
  let _tools : (R) -> @Effect.Provided[@Ai.ToolHandlers] = @Ai.HasToolHandlers::tool_handlers_cap
  ignore(_tools)
  run_agent(
    @ffi.js(self),
    input,
    thread_id,
    turn_allowance,
    tool_call_allowance,
  )
}

///|
/// One event of a streaming run (upstream `RunEvent`). `Subagent` covers the seven
/// `Subagent*` events (`kind` is the tag without the prefix); `Other` carries any event this
/// version does not model (e.g. `ModelRestarted`, events added upstream later) as encoded JSON.
#derive(Eq, Debug)
pub(all) enum RunEvent {
  RunStarted(run_id~ : String, thread_id~ : String)
  TurnStarted(turn~ : Int32)
  ModelStarted(turn~ : Int32)
  TextDelta(String)
  ReasoningDelta(String)
  ToolCallDeclared(
    tool_call_id~ : String,
    tool_name~ : String,
    parameters~ : Json,
  )
  ToolCallStarted(tool_call_id~ : String, tool_name~ : String)
  ToolProgress(tool_call_id~ : String, tool_name~ : String, result~ : Json)
  ToolCallSucceeded(tool_call_id~ : String, tool_name~ : String, result~ : Json)
  ToolCallFailed(
    tool_call_id~ : String,
    tool_name~ : String,
    error_tag~ : String,
    message~ : String,
  )
  ApprovalRequested(tool_call_id~ : String, tool_name~ : String)
  TurnCompleted(turn~ : Int32, finish_reason~ : String)
  BudgetWarning(limit~ : String, consumed~ : Int32, limit_value~ : Int32)
  CompactionPerformed(
    turn~ : Int32,
    kind~ : String,
    tokens_before~ : Int32,
    tokens_after~ : Int32,
  )
  AgentUpdate(update~ : Json)
  Subagent(
    kind~ : String,
    target_agent_id~ : String,
    child_thread_id~ : String,
    child_run_id~ : String,
    detail~ : String,
  )
  RunCompleted(output~ : Json, turns~ : Int32)
  RunFailed(error_tag~ : String, message~ : String)
  RunInterrupted(message~ : String)
  RunSuspended(reason~ : String)
  Other(tag~ : String, event~ : Json)
}

///|
fn json_str(o : Map[String, Json], key : String) -> String {
  match o.get(key) {
    Some(String(s)) => s
    _ => ""
  }
}

///|
fn json_int(o : Map[String, Json], key : String) -> Int32 {
  match o.get(key) {
    Some(Number(n, ..)) => n.to_int()
    _ => 0
  }
}

///|
/// Decode one encoded upstream `RunEvent` (`Schema.encodeSync(RunEvent)` JSON).
///
/// - **Extension**: sum view over the upstream `_tag` union.
pub fn RunEvent::from_json(event : Json) -> RunEvent {
  guard event is Object(o) else { Other(tag="", event~) }
  match json_str(o, "_tag") {
    "RunStarted" =>
      RunStarted(run_id=json_str(o, "runId"), thread_id=json_str(o, "threadId"))
    "TurnStarted" => TurnStarted(turn=json_int(o, "turn"))
    "ModelStarted" => ModelStarted(turn=json_int(o, "turn"))
    "ToolCallDeclared" =>
      ToolCallDeclared(
        tool_call_id=json_str(o, "toolCallId"),
        tool_name=json_str(o, "toolName"),
        parameters=o.get("parameters").unwrap_or(Json::null()),
      )
    "ToolProgress" =>
      ToolProgress(
        tool_call_id=json_str(o, "toolCallId"),
        tool_name=json_str(o, "toolName"),
        result=o.get("result").unwrap_or(Json::null()),
      )
    "BudgetWarning" =>
      BudgetWarning(
        limit=json_str(o, "limit"),
        consumed=json_int(o, "consumed"),
        limit_value=json_int(o, "limitValue"),
      )
    "CompactionPerformed" =>
      CompactionPerformed(
        turn=json_int(o, "turn"),
        kind=json_str(o, "kind"),
        tokens_before=json_int(o, "tokensBeforeEstimate"),
        tokens_after=json_int(o, "tokensAfterEstimate"),
      )
    "AgentUpdateEmitted" =>
      AgentUpdate(update=o.get("update").unwrap_or(Json::null()))
    "SubagentRequested"
    | "SubagentStarted"
    | "SubagentProgress"
    | "SubagentCompleted"
    | "SubagentFailed"
    | "SubagentInterrupted"
    | "SubagentJoined" as tag => {
      let detail = match o.get("summary") {
        Some(String(s)) => s
        _ =>
          match o.get("message") {
            Some(String(s)) => s
            _ => json_str(o, "reason")
          }
      }
      Subagent(
        kind=tag.clamped_view(start=8, end=tag.length()).to_owned(),
        target_agent_id=json_str(o, "targetAgentId"),
        child_thread_id=json_str(o, "childThreadId"),
        child_run_id=json_str(o, "childRunId"),
        detail~,
      )
    }
    "TextDelta" => TextDelta(json_str(o, "text"))
    "ReasoningDelta" => ReasoningDelta(json_str(o, "text"))
    "ToolCallStarted" =>
      ToolCallStarted(
        tool_call_id=json_str(o, "toolCallId"),
        tool_name=json_str(o, "toolName"),
      )
    "ToolCallSucceeded" =>
      ToolCallSucceeded(
        tool_call_id=json_str(o, "toolCallId"),
        tool_name=json_str(o, "toolName"),
        result=o.get("result").unwrap_or(Json::null()),
      )
    "ToolCallFailed" =>
      ToolCallFailed(
        tool_call_id=json_str(o, "toolCallId"),
        tool_name=json_str(o, "toolName"),
        error_tag=json_str(o, "errorTag"),
        message=json_str(o, "message"),
      )
    "ApprovalRequested" =>
      ApprovalRequested(
        tool_call_id=json_str(o, "toolCallId"),
        tool_name=json_str(o, "toolName"),
      )
    "TurnCompleted" =>
      TurnCompleted(
        turn=json_int(o, "turn"),
        finish_reason=json_str(o, "finishReason"),
      )
    "RunCompleted" =>
      RunCompleted(
        output=o.get("output").unwrap_or(Json::null()),
        turns=json_int(o, "turns"),
      )
    "RunFailed" =>
      RunFailed(
        error_tag=json_str(o, "errorTag"),
        message=json_str(o, "message"),
      )
    "RunInterrupted" => RunInterrupted(message=json_str(o, "message"))
    "RunSuspended" => RunSuspended(reason=json_str(o, "reason"))
    tag => Other(tag~, event~)
  }
}

///|
#module("effect/Effect")
extern "js" fn ffi_def_effect_map(
  eff : @ffi.Js,
  f : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "map"

///|
#module("effect/Schema")
extern "js" fn ffi_def_schema_encode_sync(schema : @ffi.Js) -> @ffi.Js = "encodeSync"

///|
#module("effect/Schema")
extern "js" fn ffi_def_schema_encode_unknown_effect(
  schema : @ffi.Js,
) -> @ffi.Js = "encodeUnknownEffect"

///|
#module("effect/Stream")
extern "js" fn ffi_def_stream_map(
  stream : @ffi.Js,
  f : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "map"

///|
#module("@yielded/agent/agent-runtime")
extern "js" fn ffi_def_ar_stream(
  agent : @ffi.Js,
  encoded : @ffi.Js,
  options : @ffi.Js,
) -> @ffi.Js = "stream"

///|
extern "js" fn ffi_def_stream_raw(
  agent : @ffi.Js,
  input : @ffi.Js,
  options : @ffi.Js,
  effect_map : (@ffi.Js, (@ffi.Js) -> @ffi.Js) -> @ffi.Js,
  schema_encode_sync : (@ffi.Js) -> @ffi.Js,
  schema_encode_unknown_effect : (@ffi.Js) -> @ffi.Js,
  stream_unwrap : (@ffi.Js) -> @ffi.Js,
  stream_map : (@ffi.Js, (@ffi.Js) -> @ffi.Js) -> @ffi.Js,
  ar_stream : (@ffi.Js, @ffi.Js, @ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (agent, input, options, effectMap, encodeSync, encodeUnknownEffect, streamUnwrap, streamMap, arStream) =>
  #|   import("@yielded/agent/run-event").then((RE) => {
  #|     const encodeEvent = encodeSync(RE.RunEvent);
  #|     return streamUnwrap(effectMap(
  #|       encodeUnknownEffect(agent.input)(input),
  #|       (encoded) => streamMap(arStream(agent, encoded, options), (ev) => encodeEvent(ev)),
  #|     ));
  #|   })

///|
fn ffi_def_stream(
  agent : @ffi.Js,
  input : @ffi.Js,
  options : @ffi.Js,
) -> @ffi.Js {
  ffi_def_stream_raw(
    agent,
    input,
    options,
    fn(eff, f) { ffi_def_effect_map(eff, f) },
    fn(s) { ffi_def_schema_encode_sync(s) },
    fn(s) { ffi_def_schema_encode_unknown_effect(s) },
    fn(eff) { ffi_def_stream_from_promise(eff) },
    fn(st, f) { ffi_def_stream_map(st, f) },
    fn(a, e, o) { ffi_def_ar_stream(a, e, o) },
  )
}

///|
#module("effect/Stream")
extern "js" fn ffi_def_stream_from_promise(p : @ffi.Js) -> @ffi.Js = "unwrap"

///|
#module("effect/Effect")
extern "js" fn ffi_def_promise(thunk : () -> @ffi.Js) -> @ffi.Js = "promise"

///|
fn decode_run_failure_js(e : @ffi.Js) -> @ffi.Js {
  if @ffi.ffi_is_mbt_error(e) {
    e
  } else {
    @ffi.js(@Effect.raw_error_or_upstream(e.cast(), decode_run_failure))
  }
}

///|
fn[In, R] stream_agent(
  agent : @ffi.Js,
  input : In,
  thread_id : String?,
  turn_allowance : Int32?,
  tool_call_allowance : Int32?,
) -> @Stream.Stream[RunEvent, Error, R] {
  let options = ffi_def_run_options(
    opt_js(thread_id),
    opt_int_js(turn_allowance),
    opt_int_js(tool_call_allowance),
  )
  let raw = ffi_def_stream_from_promise(
    ffi_def_promise(fn() { ffi_def_stream(agent, @ffi.js(input), options) }),
  )
  let handlers = ffi_def_handlers(agent)
  let raw = if @ffi.ffi_is_nullish(handlers) {
    raw
  } else {
    ffi_def_stream_provide(raw, handlers)
  }
  let events : @Stream.Stream[@ffi.Js, Error, R] = @Stream.unsafe_from_js(
    @ffi.ffi_stream_map_error(raw, decode_run_failure_js),
  )
  events.map(fn(ev) { RunEvent::from_json(@ffi.ffi_js_to_json(ev)) })
}

///|
/// Stream the run's events (text deltas, tool calls, turn boundaries, completion) instead of
/// waiting for the final result. Same environment and failures as `Agent::run`.
///
/// - **Upstream**: `@yielded/agent/agent-runtime.stream`
pub fn[
  In,
  Out,
  R : @Ai.HasLanguageModel + @Ai.HasProviderName + @Ai.HasModelName + HasThreadHistory,
] Agent::stream(
  self : Agent[In, Out],
  input : In,
  thread_id? : String,
  turn_allowance? : Int32,
  tool_call_allowance? : Int32,
) -> @Stream.Stream[RunEvent, Error, R] {
  // Bounds are type-level proofs: naming each capability keeps them checked and costs nothing.
  let _lm : (R) -> @Effect.Provided[@Ai.LanguageModel] = @Ai.HasLanguageModel::language_model_cap
  let _provider : (R) -> @Effect.Provided[@Ai.ProviderName] = @Ai.HasProviderName::provider_name_cap
  let _model : (R) -> @Effect.Provided[@Ai.ModelName] = @Ai.HasModelName::model_name_cap
  let _history : (R) -> @Effect.Provided[ThreadHistory] = HasThreadHistory::thread_history_cap
  ignore((_lm, _provider, _model, _history))
  stream_agent(
    @ffi.js(self),
    input,
    thread_id,
    turn_allowance,
    tool_call_allowance,
  )
}

///|
/// Stream a tool-using agent's events; as `Agent::stream`, plus the toolkit handlers.
///
/// - **Upstream**: `@yielded/agent/agent-runtime.stream`
pub fn[
  In,
  Out,
  R : @Ai.HasLanguageModel + @Ai.HasProviderName + @Ai.HasModelName + @Ai.HasToolHandlers + HasThreadHistory,
] ToolAgent::stream(
  self : ToolAgent[In, Out],
  input : In,
  thread_id? : String,
  turn_allowance? : Int32,
  tool_call_allowance? : Int32,
) -> @Stream.Stream[RunEvent, Error, R] {
  // Bounds are type-level proofs: naming each capability keeps them checked and costs nothing.
  let _lm : (R) -> @Effect.Provided[@Ai.LanguageModel] = @Ai.HasLanguageModel::language_model_cap
  let _provider : (R) -> @Effect.Provided[@Ai.ProviderName] = @Ai.HasProviderName::provider_name_cap
  let _model : (R) -> @Effect.Provided[@Ai.ModelName] = @Ai.HasModelName::model_name_cap
  let _history : (R) -> @Effect.Provided[ThreadHistory] = HasThreadHistory::thread_history_cap
  ignore((_lm, _provider, _model, _history))
  let _tools : (R) -> @Effect.Provided[@Ai.ToolHandlers] = @Ai.HasToolHandlers::tool_handlers_cap
  ignore(_tools)
  stream_agent(
    @ffi.js(self),
    input,
    thread_id,
    turn_allowance,
    tool_call_allowance,
  )
}
