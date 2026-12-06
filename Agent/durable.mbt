// Durable submission for typed agents: register an `Agent` with a model on a durable host,
// submit typed input, and await a typed settlement.

///|
/// One agent registered on a durable host (`@AgentPlatformNode.node_host_layer`, …): the agent
/// definition, the model layer every attempt is built with, and the definition versions the
/// host records with each submission.
#external
pub type Registration

///|
extern "js" fn ffi_durable_registration(
  def : @ffi.Js,
  model : @ffi.Js,
  handlers : @ffi.Js,
  version : String,
  tool_names : FixedArray[String],
) -> @ffi.Js =
  #| (def, model, handlers, version, toolNames) => ({
  #|   agent: def,
  #|   model,
  #|   // Hosts merge these into `model` (see `registration_entries`).
  #|   handlers: handlers ?? undefined,
  #|   definitions: {
  #|     agent: { id: def.id, version },
  #|     model: { version },
  #|     tools: { names: Array.from(toolNames) },
  #|   },
  #| })

///|
extern "js" fn ffi_durable_tool_names(def : @ffi.Js) -> FixedArray[String] =
  #| (def) => Object.keys(def.toolkit?.tools ?? {})

///|
extern "js" fn ffi_durable_registration_version(reg : @ffi.Js) -> String =
  #| (r) => String(r?.definitions?.agent?.version ?? "1")

///|
/// Return the registration version string recorded with every durable submission.
///
/// - **Extension**: version accessor for `@Agent.Registration`.
pub fn Registration::version(self : Registration) -> String {
  ffi_durable_registration_version(@ffi.js(self))
}

///|
/// Register this agent for durable execution. Every attempt gets a fresh instance of `model`
/// (with the agent's own `AgentTool` handlers merged in), so a scripted model replays from its
/// first turn on each attempt. The layer cannot fail (upstream requires `Layer<…, never>`):
/// acquire fallible resources lazily inside the model or tools. `version` is recorded with every submission; bump it when the
/// instructions, model or tools change in ways retained work must notice.
///
/// ```mbt nocheck
/// let reg = greeter.register(
///   model=@AgentTesting.scripted_model_layer([Output(Json::string("Hi"))]),
/// )
/// ```
///
/// - **Extension**: builds an `@yielded/agent/agent-registration.AgentRegistration` entry
///   (agent + model + definition digest input) from a typed `Agent`.
pub fn[
  In,
  Out,
  M : @Ai.HasLanguageModel + @Ai.HasProviderName + @Ai.HasModelName,
] Agent::register(
  self : Agent[In, Out],
  model~ : @Effect.Layer[M, @Effect.NoError, @Effect.NoEnv],
  version~ : String = "1",
) -> Registration {
  let _lm : (M) -> @Effect.Provided[@Ai.LanguageModel] = @Ai.HasLanguageModel::language_model_cap
  let _provider : (M) -> @Effect.Provided[@Ai.ProviderName] = @Ai.HasProviderName::provider_name_cap
  let _model : (M) -> @Effect.Provided[@Ai.ModelName] = @Ai.HasModelName::model_name_cap
  ignore((_lm, _provider, _model))
  let def = @ffi.js(self)
  ffi_durable_registration(
    def,
    @ffi.js(model),
    ffi_def_handlers(def),
    version,
    ffi_durable_tool_names(def),
  ).cast()
}

///|
/// Register a `ToolAgent` for durable execution: like `Agent::register`, plus the toolkit's
/// handlers (`toolkit.to_layer(...)`), merged into every attempt's model layer.
///
/// - **Extension**: `AgentRegistration` entry whose model layer also provides `ToolHandlers`.
pub fn[
  In,
  Out,
  M : @Ai.HasLanguageModel + @Ai.HasProviderName + @Ai.HasModelName,
] ToolAgent::register(
  self : ToolAgent[In, Out],
  model~ : @Effect.Layer[M, @Effect.NoError, @Effect.NoEnv],
  handlers~ : @Effect.Layer[
    @Effect.Provided[@Ai.ToolHandlers],
    @Effect.NoError,
    @Effect.NoEnv,
  ],
  version~ : String = "1",
) -> Registration {
  let _lm : (M) -> @Effect.Provided[@Ai.LanguageModel] = @Ai.HasLanguageModel::language_model_cap
  let _provider : (M) -> @Effect.Provided[@Ai.ProviderName] = @Ai.HasProviderName::provider_name_cap
  let _model : (M) -> @Effect.Provided[@Ai.ModelName] = @Ai.HasModelName::model_name_cap
  ignore((_lm, _provider, _model))
  let def = @ffi.js(self)
  ffi_durable_registration(
    def,
    @ffi.js(model),
    @ffi.js(handlers),
    version,
    ffi_durable_tool_names(def),
  ).cast()
}

///|
#module("effect/Layer")
extern "js" fn ffi_durable_layer_merge(a : @ffi.Js, b : @ffi.Js) -> @ffi.Js = "merge"

///|
#module("effect/Effect")
extern "js" fn ffi_durable_effect_flat_map(
  eff : @ffi.Js,
  f : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "flatMap"

///|
#module("effect/Effect")
extern "js" fn ffi_durable_effect_map(
  eff : @ffi.Js,
  f : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js = "map"

///|
#module("effect/Effect")
extern "js" fn ffi_durable_effect_succeed(value : @ffi.Js) -> @ffi.Js = "succeed"

///|
#module("effect/Schema")
extern "js" fn ffi_durable_schema_decode_unknown_effect(
  schema : @ffi.Js,
) -> @ffi.Js = "decodeUnknownEffect"

///|
#module("effect/Schema")
extern "js" fn ffi_durable_schema_to_codec_json(schema : @ffi.Js) -> @ffi.Js = "toCodecJson"

///|
extern "js" fn ffi_durable_entries_raw(
  regs : FixedArray[Registration],
  layer_merge : (@ffi.Js, @ffi.Js) -> @ffi.Js,
) -> HostRegistrations =
  #| (regs, layerMerge) => Promise.resolve(Array.from(regs, (r) => ({
  #|   agent: r.agent,
  #|   model: r.handlers === undefined ? r.model : layerMerge(r.model, r.handlers),
  #|   definitions: r.definitions,
  #| })))

///|
fn ffi_durable_entries(regs : FixedArray[Registration]) -> HostRegistrations {
  ffi_durable_entries_raw(regs, fn(a, b) { ffi_durable_layer_merge(a, b) })
}

///|
/// The `AgentRegistration[]` a durable host layer expects, still loading (host layers are built
/// lazily and await it). Host overlays such as `@AgentPlatformNode.node_host_layer` consume it.
#external
pub type HostRegistrations

///|
/// Prepare `registrations` for a durable host layer.
///
/// - **Extension**: merges each agent's own tool handlers into its model layer.
pub fn registration_entries(
  registrations : ArrayView[Registration],
) -> HostRegistrations {
  ffi_durable_entries(FixedArray::from_iter(registrations.iter()))
}

///|
/// How a durable submission settled.
pub(all) enum Outcome[Out] {
  /// The run finished; its output, decoded with the agent's output schema.
  Completed(Out)
  /// The run failed. `error_tag` names the failure (`AiError`, `AgentOutputError`, …).
  Failed(error_tag~ : String, message~ : String)
  /// The submission was aborted before it finished.
  Aborted(message~ : String)
}

///|
/// A settled durable submission.
pub struct Settled[Out] {
  submission_id : String
  run_id : String?
  outcome : Outcome[Out]
  usage : RunUsage
}

///|
extern "js" fn ffi_durable_submit(
  runtime : @ffi.Js,
  def : @ffi.Js,
  input : @ffi.Js,
  thread_id : String,
  principal : String,
  idempotency_key : String,
) -> @ffi.Js =
  #| (rt, def, input, threadId, principal, idempotencyKey) =>
  #|   rt.submitRegistered({ definition: def }, input, { threadId, principal, idempotencyKey })

///|
/// Submit `input` to this agent on the durable host in the environment. The agent must be one
/// of the host's registrations (`Agent::register`). Submissions are idempotent per
/// (`thread_id`, `idempotency_key`): resubmitting returns the original receipt. Submissions on
/// one thread run in order and share its history.
///
/// - **Extension**: typed front for `DurableAgentRuntime.submitRegistered` (the generated
///   `DurableAgentRuntime::submit_registered` stays available).
pub fn[In, Out, R : HasDurableAgentRuntime] Agent::submit(
  self : Agent[In, Out],
  input : In,
  thread_id~ : String,
  idempotency_key~ : String,
  principal~ : String = "app",
) -> @Effect.Effect[Receipt, Error, R] {
  let def = @ffi.js(self)
  @Effect.gen(g => {
    let runtime = durable_agent_runtime().bind(g)
    let submitted : @Effect.Effect[@ffi.Js, Error, R] = @Effect.Effect::decode_error_or_upstream_raw(
      @Effect.unsafe_from_js(
        ffi_durable_submit(
          @ffi.js(runtime),
          def,
          @ffi.js(input),
          thread_id,
          principal,
          idempotency_key,
        ),
      ),
      decode_durable_failure,
    )
    submitted.bind(g).cast()
  })
}

///|
extern "js" fn ffi_durable_await_raw(
  runtime : @ffi.Js,
  def : @ffi.Js,
  receipt : @ffi.Js,
  effect_flat_map : (@ffi.Js, (@ffi.Js) -> @ffi.Js) -> @ffi.Js,
  effect_map : (@ffi.Js, (@ffi.Js) -> @ffi.Js) -> @ffi.Js,
  effect_succeed : (@ffi.Js) -> @ffi.Js,
  decode_unknown_effect : (@ffi.Js) -> @ffi.Js,
  to_codec_json : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (rt, def, receipt, effectFlatMap, effectMap, effectSucceed, decodeUnknownEffect, toCodecJson) =>
  #|   effectFlatMap(rt.awaitSettlementRecord(receipt), (rec) => {
  #|     const usage = rec.usageSummary ?? {};
  #|     const base = {
  #|       submissionId: rec.submissionId,
  #|       runId: rec.runId,
  #|       usage: {
  #|         modelCalls: usage.modelCalls ?? 0,
  #|         inputTokens: usage.inputTokens?.total ?? 0,
  #|         outputTokens: usage.outputTokens?.total ?? 0,
  #|         costMicrousd: usage.costMicrousd ?? 0,
  #|       },
  #|     };
  #|     if (rec.outcome === "completed") {
  #|       const decode = decodeUnknownEffect(toCodecJson(def.output));
  #|       return effectMap(decode(rec.result), (output) => ({ ...base, outcome: "completed", output }));
  #|     }
  #|     const reason = rec.result?.diagnostic?.reasons?.[0];
  #|     const error = reason?.error?.cause ?? reason?.error ?? reason?.defect ?? rec.result ?? {};
  #|     return effectSucceed({
  #|       ...base,
  #|       outcome: rec.outcome,
  #|       errorTag: String(error.errorTag ?? error._tag ?? reason?._tag ?? "Unknown"),
  #|       message: String(error.message ?? rec.result?.reason ?? rec.outcome),
  #|     });
  #|   })

///|
fn ffi_durable_await(
  runtime : @ffi.Js,
  def : @ffi.Js,
  receipt : @ffi.Js,
) -> @ffi.Js {
  ffi_durable_await_raw(
    runtime,
    def,
    receipt,
    fn(eff, f) { ffi_durable_effect_flat_map(eff, f) },
    fn(eff, f) { ffi_durable_effect_map(eff, f) },
    fn(v) { ffi_durable_effect_succeed(v) },
    fn(s) { ffi_durable_schema_decode_unknown_effect(s) },
    fn(s) { ffi_durable_schema_to_codec_json(s) },
  )
}

///|
/// Wait until the submission behind `receipt` settles and decode its output with this agent's
/// output schema. Settling is final: a failed or aborted run is a `Settled` value with that
/// `outcome`, not an error. Errors are about reaching the settlement (`OperationDenied`,
/// storage failures) or decoding the stored output.
///
/// - **Extension**: typed front for `DurableAgentRuntime.awaitSettlementRecord` (the generated
///   `DurableAgentRuntime::await_settlement_record` stays available).
pub fn[In, Out, R : HasDurableAgentRuntime] Agent::await_settled(
  self : Agent[In, Out],
  receipt : Receipt,
) -> @Effect.Effect[Settled[Out], Error, R] {
  let def = @ffi.js(self)
  @Effect.gen(g => {
    let runtime = durable_agent_runtime().bind(g)
    let raw = ffi_durable_await(@ffi.js(runtime), def, @ffi.js(receipt))
    let rec : @Effect.Effect[@ffi.Js, Error, R] = @Effect.Effect::decode_error_or_upstream_raw(
      @Effect.unsafe_from_js(raw),
      decode_durable_failure,
    )
    decode_settled(rec.bind(g))
  })
}

///|
fn[Out] decode_settled(r : @ffi.Js) -> Settled[Out] {
  let run_id = @ffi.ffi_get(r, "runId")
  {
    submission_id: ffi_def_str(r, "submissionId"),
    run_id: if @ffi.ffi_is_nullish(run_id) {
      None
    } else {
      Some(run_id.cast())
    },
    outcome: match ffi_def_str(r, "outcome") {
      "completed" => Completed(@ffi.ffi_get(r, "output").cast())
      "failed" =>
        Failed(
          error_tag=ffi_def_str(r, "errorTag"),
          message=ffi_def_str(r, "message"),
        )
      _ => Aborted(message=ffi_def_str(r, "message"))
    },
    usage: decode_run_usage(@ffi.ffi_get(r, "usage")),
  }
}

///|
/// `DurableSubmitFailure | BindingUnavailable` and `DurableAwaitFailure`, decoded.
fn decode_durable_failure(raw : @Effect.RawError) -> Error? {
  let e : Error = match raw.tag() {
    "AgentInputError" => AgentInputError::from_raw(raw)
    "DigestError" => DigestError::from_raw(raw)
    "AdmissionConflict" => AdmissionConflict::from_raw(raw)
    "AdmissionPolicyError" => AdmissionPolicyError::from_raw(raw)
    "LedgerError" => LedgerError::from_raw(raw)
    "OwnershipLost" => OwnershipLost::from_raw(raw)
    "ThreadStoreError" => ThreadStoreError::from_raw(raw)
    "ThreadNotMaterialized" => ThreadNotMaterialized::from_raw(raw)
    "AppendConflict" => AppendConflict::from_raw(raw)
    "DurableRuntimeFailpointError" =>
      DurableRuntimeFailpointError::from_raw(raw)
    "BindingUnavailable" => BindingUnavailable::from_raw(raw)
    "SettlementConflict" => SettlementConflict::from_raw(raw)
    "OperationDenied" => OperationDenied::from_raw(raw)
    _ => return None
  }
  Some(e)
}

///|
/// `Agent::submit` for a `ToolAgent`.
///
/// - **Extension**: typed front for `DurableAgentRuntime.submitRegistered`.
pub fn[In, Out, R : HasDurableAgentRuntime] ToolAgent::submit(
  self : ToolAgent[In, Out],
  input : In,
  thread_id~ : String,
  idempotency_key~ : String,
  principal~ : String = "app",
) -> @Effect.Effect[Receipt, Error, R] {
  let agent : Agent[In, Out] = @ffi.js(self).cast()
  agent.submit(input, thread_id~, idempotency_key~, principal~)
}

///|
/// `Agent::await_settled` for a `ToolAgent`.
///
/// - **Extension**: typed front for `DurableAgentRuntime.awaitSettlementRecord`.
pub fn[In, Out, R : HasDurableAgentRuntime] ToolAgent::await_settled(
  self : ToolAgent[In, Out],
  receipt : Receipt,
) -> @Effect.Effect[Settled[Out], Error, R] {
  let agent : Agent[In, Out] = @ffi.js(self).cast()
  agent.await_settled(receipt)
}

///|
/// One canonical record of a durable thread, as `Agent::observe` yields it.
pub struct DurableRecord {
  /// Position in the thread (1-based, gapless).
  sequence : Int32
  /// Adapter offset: pass it as `after` to resume observing after this record.
  offset : String
  /// The record's payload tag: `ThreadCreated`, `UserInputRecorded`, `ModelResponseRecorded`,
  /// `ToolResultRecorded`, `SubmissionSettled`, …
  kind : String
  /// The run the record belongs to, when it belongs to one.
  run_id : String?
  /// ISO-8601 timestamp at which the record was committed.
  created_at : String
  /// The full payload.
  payload : Json
}

///|
#module("effect/Stream")
extern "js" fn ffi_durable_take_until(
  stream : @ffi.Js,
  pred : @ffi.Js,
) -> @ffi.Js = "takeUntil"

///|
extern "js" fn ffi_durable_observe(
  runtime : @ffi.Js,
  receipt : @ffi.Js,
  after : @ffi.Js,
) -> @ffi.Js =
  #| (rt, receipt, after) => rt.observe(receipt, after === undefined ? undefined : { after })

///|
extern "js" fn ffi_durable_settles(receipt : @ffi.Js) -> @ffi.Js =
  #| (receipt) => (e) => e?.record?.payload?._tag === "SubmissionSettled" &&
  #|   e.record.payload.submissionId === receipt.submissionId

///|
fn decode_durable_record(e : @ffi.Js) -> DurableRecord {
  let record = @ffi.ffi_get(e, "record")
  let payload = @ffi.ffi_get(record, "payload")
  let run_id = @ffi.ffi_get(payload, "runId")
  {
    sequence: ffi_def_int(e, "sequence"),
    offset: ffi_def_str(e, "offset"),
    kind: ffi_def_str(payload, "_tag"),
    run_id: if @ffi.ffi_is_nullish(run_id) {
      None
    } else {
      Some(run_id.cast())
    },
    created_at: ffi_def_str(record, "createdAt"),
    payload: @ffi.ffi_js_to_json(payload),
  }
}

///|
/// Follow the thread of the submission behind `receipt`, from its start (or after the record
/// at offset `after`), and end with this submission's `SubmissionSettled` record. Records come
/// from the durable log, so observing again replays them, and a restarted host continues.
///
/// - **Extension**: typed front for `DurableAgentRuntime.observe`, bounded by the settlement.
pub fn[In, Out, R : HasDurableAgentRuntime] Agent::observe(
  self : Agent[In, Out],
  receipt : Receipt,
  after? : String,
) -> @Stream.Stream[DurableRecord, Error, R] {
  ignore(self)
  let start : @Effect.Effect[@Stream.Stream[DurableRecord, Error, R], Error, R] = durable_agent_runtime().map(fn(
      runtime,
    ) {
      let raw = ffi_durable_take_until(
        ffi_durable_observe(@ffi.js(runtime), @ffi.js(receipt), opt_js(after)),
        ffi_durable_settles(@ffi.js(receipt)),
      )
      let records : @Stream.Stream[@ffi.Js, Error, R] = @Stream.unsafe_from_js(
        @ffi.ffi_stream_map_error(raw, decode_durable_failure_js),
      )
      records.map(decode_durable_record)
    },
  )
  @Stream.unwrap(start)
}

///|
fn decode_durable_failure_js(e : @ffi.Js) -> @ffi.Js {
  if @ffi.ffi_is_mbt_error(e) {
    e
  } else {
    @ffi.js(@Effect.raw_error_or_upstream(e.cast(), decode_durable_failure))
  }
}

///|
/// `Agent::observe` for a `ToolAgent`.
///
/// - **Extension**: typed front for `DurableAgentRuntime.observe`, bounded by the settlement.
pub fn[In, Out, R : HasDurableAgentRuntime] ToolAgent::observe(
  self : ToolAgent[In, Out],
  receipt : Receipt,
  after? : String,
) -> @Stream.Stream[DurableRecord, Error, R] {
  let agent : Agent[In, Out] = @ffi.js(self).cast()
  agent.observe(receipt, after?)
}

///|
extern "js" fn ffi_durable_decode_record_raw(
  def : @ffi.Js,
  rec : @ffi.Js,
  effect_map : (@ffi.Js, (@ffi.Js) -> @ffi.Js) -> @ffi.Js,
  effect_succeed : (@ffi.Js) -> @ffi.Js,
  decode_unknown_effect : (@ffi.Js) -> @ffi.Js,
  to_codec_json : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (def, rec, effectMap, effectSucceed, decodeUnknownEffect, toCodecJson) => {
  #|   const usage = rec.usageSummary ?? {};
  #|   const base = {
  #|     submissionId: rec.submissionId,
  #|     runId: rec.runId,
  #|     usage: {
  #|       modelCalls: usage.modelCalls ?? 0,
  #|       inputTokens: usage.inputTokens?.total ?? 0,
  #|       outputTokens: usage.outputTokens?.total ?? 0,
  #|       costMicrousd: usage.costMicrousd ?? 0,
  #|     },
  #|   };
  #|   if (rec.outcome === "completed") {
  #|     const decode = decodeUnknownEffect(toCodecJson(def.output));
  #|     return effectMap(decode(rec.result), (output) => ({
  #|       ...base,
  #|       outcome: "completed",
  #|       output,
  #|     }));
  #|   }
  #|   const reason = rec.result?.diagnostic?.reasons?.[0];
  #|   const error = reason?.error?.cause ?? reason?.error ?? reason?.defect ?? rec.result ?? {};
  #|   return effectSucceed({
  #|     ...base,
  #|     outcome: rec.outcome,
  #|     errorTag: String(error.errorTag ?? error._tag ?? reason?._tag ?? "Unknown"),
  #|     message: String(error.message ?? rec.result?.reason ?? rec.outcome),
  #|   });
  #| }

///|
fn ffi_durable_decode_record(def : @ffi.Js, rec : @ffi.Js) -> @ffi.Js {
  ffi_durable_decode_record_raw(
    def,
    rec,
    fn(eff, f) { ffi_durable_effect_map(eff, f) },
    fn(v) { ffi_durable_effect_succeed(v) },
    fn(s) { ffi_durable_schema_decode_unknown_effect(s) },
    fn(s) { ffi_durable_schema_to_codec_json(s) },
  )
}

///|
/// Decode a settled durable submission record (returned by `CloudflareThreadClient::await_settlement_record`
/// or `DurableAgentRuntime::await_settlement_record`) using this agent's output schema.
///
/// - **Extension**: typed output decoder for `SubmissionSettledRecord`.
pub fn[In, Out, R] Agent::decode_settled_record(
  self : Agent[In, Out],
  record : SubmissionSettledRecord,
) -> @Effect.Effect[Settled[Out], Error, R] {
  let def = @ffi.js(self)
  let raw = ffi_durable_decode_record(def, @ffi.js(record))
  let decoded : @Effect.Effect[@ffi.Js, Error, R] = @Effect.Effect::decode_error_or_upstream_raw(
    @Effect.unsafe_from_js(raw),
    decode_durable_failure,
  )
  decoded.map(decode_settled)
}

///|
/// `Agent::decode_settled_record` for a `ToolAgent`.
///
/// - **Extension**: typed output decoder for `SubmissionSettledRecord`.
pub fn[In, Out, R] ToolAgent::decode_settled_record(
  self : ToolAgent[In, Out],
  record : SubmissionSettledRecord,
) -> @Effect.Effect[Settled[Out], Error, R] {
  let agent : Agent[In, Out] = @ffi.js(self).cast()
  agent.decode_settled_record(record)
}
