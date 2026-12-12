# Changelog

## [0.7.1] - 2026-12-12

_Changes since `dc16b3877a7f22f03654d3497c3d90fef7ffe06e`_

### Bug Fixes

- fix(package): ship only packages and standard docs (#2) (`3f99bee`)

### Performance & Refactors

- perf(ffi): replace core dynamic imports with static #module bindings (`0353509`)

### Other Changes

- ci: source the local registry env.sh when present (`362b59e`)
- build: moonfmt output is canonical for generated code (`be12742`)
- chore: bump opraying/effect to latest local version (`d5b800a`)
- docs: update BUILD.md effect dependency to opraying/effect@0.7.0 (`9a3aaf3`)
- docs: unify AGENTS.md to standard mbt-* template (`e6735c9`)
- docs: add Hand-written sources map to README (`a6803da`)
- chore: manage generated bindings via mbt-generated submodule and tracked symlinks (`0a87f4e`)
- docs: rewrite the README around scripts, design, and an example (`95c6640`)

## [0.7.0] - 2026-12-12

_Changes since `dc16b3877a7f22f03654d3497c3d90fef7ffe06e`_

### Performance & Refactors

- perf(ffi): replace core dynamic imports with static #module bindings (`0353509`)

### Other Changes

- ci: source the local registry env.sh when present (`362b59e`)
- build: moonfmt output is canonical for generated code (`be12742`)
- chore: bump opraying/effect to latest local version (`d5b800a`)
- docs: update BUILD.md effect dependency to opraying/effect@0.7.0 (`9a3aaf3`)
- docs: unify AGENTS.md to standard mbt-* template (`e6735c9`)
- docs: add Hand-written sources map to README (`a6803da`)
- chore: manage generated bindings via mbt-generated submodule and tracked symlinks (`0a87f4e`)
- docs: rewrite the README around scripts, design, and an example (`95c6640`)

## 0.7.0 — 2026-11-30

- **Breaking**:
  - Re-release of `0.6.1` under a minor version. `0.6.1` moved `opraying/effect` from `0.6.0` to `0.7.0` in a patch release; `opraying/effect@0.7.0` renames the remaining companion constructors (`*_make` -> `Xxx::make`, see its changelog), so a consumer that calls them has to migrate. The public API and the code of `opraying/agent` are identical to `0.6.1`.

## 0.6.1 — 2026-11-29

- **Superseded by `0.7.0`**: this patch release moves `opraying/effect` from `0.6.0` to `0.7.0`, which is a breaking change for consumers (see `0.7.0`). Use `0.7.0`, or stay on `0.6.0` to keep `opraying/effect@0.6.0`.
- **Fixed**:
  - Normalized `Error`-channel boundaries on `@AgentPlatformNode.node_host_layer` (`AgentPlatformNode/host.mbt`) via `@Effect.Layer::decode_error_to_upstream` so promise/layer setup rejections cannot leak raw JS errors.
  - Upgraded `opraying/effect` dependency to `0.7.0` (source-level `Effect::from_js_error`, `Layer::decode_error_to_upstream`, `Stream`, and `Async::from_async` `UpstreamError` normalization).
- **Changed**:
  - Aligned companion `Type::make` owner-tracking, rollback on dry/rejected exports, and name-affinity guard in `scripts/gen-agent.mjs` with `mbt-ui`.

## 0.6.0 — 2026-11-29

- **Breaking**:
  - Promoted module-level companion constructors (`*_make` returning the module's primary type `Xxx`) to static type methods `Xxx::make(...)` across generated `@yielded/*` packages (`AgentAiDecision.auto_model_make` -> `AutoModel::make`).
  - Removed 38 internal/redundant opaque option-bag handles (along with their `::from_json` builders) replaced by flattened parameters or typed `H::make(...)` constructors:
    - `Agent`: `DurableAgentRuntimeOptions`, `DurableAgentRuntimeRequest`, `FailureDiagnosticContext`, `MemoryAccess`, `MessageDeliveryRequest`, `ScheduleDriverKey`, `ScheduleManagementAuthorization`, `ScheduleStoreKey`, `ScheduleStoreRequest`, `ScheduleTransitionKey`, `ScheduleTransitionLeft`, `SchedulingScope`, `SpawnDelegation`, `SubagentRuntimeOptions`, `SubscriptionAuthorizerScope`, `SubscriptionDriverKey`, `SubscriptionKey`, `SubscriptionStoreKey`, `SubscriptionsScope`, `ThreadImportAdmission`, `ThreadStoreConformanceRequest`, `ThreadTransferSelf`, `ThreadWorkEntry`, `ThreadWorkNext`, `ToolBrokerPassOptions`, `WorkerDeclaration`
    - `AgentPlatformCloudflare`: `AlarmRef`, `BrowserRestCaptureOptions`, `MemoryAccess`, `ProviderOptions`, `RestOptions`, `ThreadMaintenanceAdmission`, `ThreadMaintenanceAlarmInput`
    - `AgentStorageCloudflare`: `RoutedPortOptions`
    - `AgentStoragePostgres`: `PostgresStorageOptions`
    - `AgentStorageSql`: `SqlSubscriptionStoreOptions`
    - `AgentStorageSqlite`: `SqliteStorageOptions`, `SqliteThreadStoreOptions`
- **Added**:
  - **Typed `H::make(...)` builders on input-only opaque option handles (`scripts/gen-agent.mjs`)** and unified required/optional option-bag extraction (`scripts/tsrs-ir.mjs` IR v12).
  - **`Error`-channel soundness (`UpstreamError` normalization)**: Wrapped `cloudflare_thread_object_class` and `cloudflare_await_settled` (`AgentPlatformCloudflare/host.mbt`) with `@Effect.Effect::decode_error_to_upstream` alongside `opraying/effect@0.6.0` core boundary normalization.
- **Changed**:
  - Upgraded `opraying/effect` dependency to `0.6.0`.
  - Strict CI gates: `scripts/test-cloudflare-workerd.sh` now fails if native `workerd` is missing unless `AGENT_ALLOW_NO_WORKERD=1`, and `scripts/ci.sh` fails if `check-callability.mjs` is missing unless `SKIP_CALLABILITY=1`.

## 0.5.1 — 2026-11-29

- **Breaking**:
  - Constrained `cloudflare_client_layer` (`AgentPlatformCloudflare/host.mbt`) to accept `CloudflareWorkerEnv` instead of an unconstrained generic type parameter `V`; added `CloudflareWorkerEnv::unsafe_from_any` for runtime Worker `env` objects.
  - Fixed `scripts/tsrs-ir.mjs` `isParamOptional` parameter optionality detection (removing false matches against nested `| undefined` fields) and arrow `=>` depth tracking in `splitUnionTop`, plus tightened `scripts/gen-agent.mjs` optional fallback.
- **Added**:
  - `Registration::version(self)` (`Agent/durable.mbt`) returning the registered agent version string, and optional `registration? : @Agent.Registration` parameter on `cloudflare_submit` / `cloudflare_submit_tool_agent`.
  - `scripts/test-cloudflare-workerd.sh` wired into `scripts/ci.sh` verifying live SQLite Durable Object settlement, idempotent replay, and `AdmissionConflict` (`409`) directly on a native `workerd` process with deterministic shutdown cleanup.
- **Changed**:
  - Upgraded `opraying/effect` dependency to `0.5.0`.

## 0.5.0 — 2026-11-29

- **Cloudflare Durable Object host & Worker client overlay (`AgentPlatformCloudflare/host.mbt`)**:
  - `ThreadObjectClass`, `cloudflare_thread_object_class`, and `install_global_thread_object_class` build and expose an `effect-cf` Durable Object class from `@Agent.Registration` values.
  - `CloudflareWorkerEnv`, `cloudflare_client_layer`, `cloudflare_submit` / `cloudflare_submit_tool_agent`, and `cloudflare_await_settled` / `cloudflare_await_settled_tool_agent` provide end-to-end typed Worker client submission and settlement decoding over `CloudflareThreadClient` RPC.
  - `Agent::decode_settled_record` and `ToolAgent::decode_settled_record` in `Agent/durable.mbt` decode `SubmissionSettledRecord` values against an agent's output schema.
- **Generator improvements (`scripts/gen-agent.mjs`)**:
  - Partial required-bag flattening (`mappedReqCount === reqFieldCount`) preserves typed required fields when an optional callback field is unmappable.
  - **Breaking**: Expanding partial required bags replaces opaque `options?` handles on `messaging_send` (`MessagingOptions` -> `idempotency_key~`), `subagent_start` (`SubagentOptions` -> `idempotency_key~`, `budget_scope?`), `BrowserCdp::send` (`BrowserCdpRequest` -> `method_~`, `target_id?`, `frame_id?`), and `MessageDeliveryStore::list` (`MessageDeliveryStoreRequest` -> `owner_thread_id~`, `limit~`, `after?`, `pending_only?`, `pending_worker?`).
  - Plain-object opaque handle `from_json` constructors check `!handOverlay.constructedTypes?.has(hName)` so API return types (`MemoryIndexSearch::from_json`, `TransferManifest::from_json`) also get JSON builders.

## 0.4.2 — 2026-11-29

- **Upgrade `opraying/effect` to `0.4.4`** and regenerate all `@yielded/*` packages against `effect@4.1.7`.

## 0.4.1 — 2026-11-29

- Aligned `opraying/effect` dependency to `0.4.3` and npm `effect` / `@effect/*` to `4.1.7`.

## 0.4.0

- **Async from the standard library**: packages import `moonbitlang/core/async` (with `allow-experimental-packages`) instead of the standalone `moonbitlang/async` module, and `moonbitlang/async@0.22.10` is dropped from `moon.mod`. `scripts/check-tree.sh` guards both paths.
- **Depends on `opraying/effect@0.4.0`** (was `0.3.13`), which also no longer depends on `moonbitlang/async`, so the module's dependency tree no longer pulls it in.
- No public API changes: every package interface matches 0.3.6.
- `scripts/test-sdk-consumer.sh`: the demo now annotates `@Agent.in_memory_layer()` with its real output type (`@Agent.InMemoryProvided`), so the consumer check passes again.

## 0.3.6

- **Upgrade `opraying/effect` to `0.3.13`**: Updated `moon.mod` dependency from `opraying/effect@0.3.12` to `opraying/effect@0.3.13`, updated affected inference cases (`@Observe.otlp_json_layer` `Provided[Flusher]` return layer and `@Jose.jwt_sign_private`), and aligned `scripts/infer-env.mjs` with `with fn` method formatting.
- **100% `@yielded/agent*` API parity**:
  - Updated `scripts/check-parity.mjs` to scan all non-test `.mbt` files in each package.
  - Bound the remaining 11 upstream exports in hand-written overlays (`Agent`: `thread_make_memory_store`, `thread_projection_maintenance_drain_due`, `wake_scheduler_make_wake_subscription_hub` + `WakeSubscriptionHub`; `AgentTesting`: `docs_researcher_toolkit`, `durable_coordinator_conformance` + `DurableCoordinatorConformanceViolation`, `travel_planner_make_phase6_travel_planner_bindings`, `travel_planner_travel_coordinator_toolkit`; `AgentPlatformCloudflare`: `alarm_publish_committed`, `cloudflare_scheduling_make_schedule_owner_object_class`, `cloudflare_subscriptions_make_subscription_partition_object_class`, `thread_object_layer_in_host`), bringing all 11 `@yielded/agent*` packages to `1` (100.0%) parity.
  - Added blackbox runtime tests covering the new `Agent`, `AgentTesting`, and `AgentPlatformCloudflare` bindings.

## 0.3.5

- **`Agent::observe(receipt, after?)`** returns a `Stream[DurableRecord, Error, R : HasDurableAgentRuntime]`. It follows the submission's thread in the durable log and ends with that submission's `SubmissionSettled` record, whereas the upstream `observe` never ends. Each `DurableRecord` carries `sequence`, `offset`, `kind` (the payload tag), `run_id`, `created_at` and `payload : Json`. Pass `after=record.offset` to resume.
- **Durable `ToolAgent`**: `ToolAgent::register(model~, handlers~, version~)` merges the handler layer into every attempt's model layer. `ToolAgent::submit`, `ToolAgent::await_settled` and `ToolAgent::observe` match the `Agent` versions.
- **Tests:**
  - durable tool calls through `AgentTool` handlers and through a `ToolAgent` handler layer;
  - `observe` from the start and resumed after an offset.

## 0.3.4

- **Restores `DurableAgentRuntime::submit_registered`, `DurableAgentRuntime::await_settlement_record` and `DurableAgentRuntimeOptions`.** 0.3.3 dropped them by mistake: the new `Agent::submit` / `Agent::await_settled` overlays recorded those upstream methods as their own, and the generator then skipped the generated bindings. The overlays are now marked as extensions, so both layers exist.
- `ci.sh` step 12: when the version has no API baseline yet, diff against the newest earlier release, and fail on removals unless the top CHANGELOG entry declares them (`**Breaking**`). This catches the 0.3.3 slip.

## 0.3.3

- **Durable submission for typed agents.**
  - `Agent::register(model~, version~)` builds a host registration. The agent's own `AgentTool` handlers are merged into the model layer.
  - `Agent::submit(input, thread_id~, idempotency_key~, principal~)` returns a `Receipt` and needs `HasDurableAgentRuntime`.
  - `Agent::await_settled(receipt)` returns a `Settled[Out]`: `outcome : Outcome[Out]` is `Completed(Out)`, `Failed(error_tag~, message~)` or `Aborted(message~)`, plus `submission_id`, `run_id` and `usage`. The completed output is decoded with the agent's output schema. Admission and settlement failures decode into their suberrors.
- **`@AgentPlatformNode.node_host_layer(registrations, filename~, deployment_id~, producer_id~, worker_concurrency?)`**: a Node durable host over one SQLite file, with WebCrypto provided.
- **`@AgentTesting.scripted_model_layer(turns)`**: the scripted model without thread stores, which is what a durable host needs.
- **Tests:** offline end-to-end test on a temporary SQLite file covering a completed run with typed output, idempotent resubmission, and a failed run. Inference cases 101 (`submit` needs a durable host) and 102 (the Node host satisfies `submit` and `await_settled`).
- Additive.

## 0.3.2

- **`@Agent.AgentTool`**: `AgentTool::new(tool, handler)` pairs an `@Ai.Tool` with its MoonBit handler. `Agent::new(..., tools=[...])` builds the toolkit from those pairs and provides the handlers to every `run` / `stream` of that agent. No tool can be missing a handler, and the environment needs no `@Ai.HasToolHandlers`. Handlers are kept in a `WeakMap` beside the upstream definition, because `Agent.make` returns a frozen object. Covered by a run + stream test and inference case 100.
- Test: a second run with `thread_id` continues the same thread (same `thread_id`, new `run_id`).
- `examples/greeter` also runs a tool-using calculator agent.
- Additive (`tools?` is a new optional parameter of `Agent::new`).

## 0.3.1

- **Depends on `opraying/effect@0.3.12`.** `effect`'s `TimeoutError` in error channels (Cloudflare alarm handler) now decodes into `@Effect.TimeoutError`. Every concrete error-union member now has a MoonBit error type; the only names without one are TypeScript type parameters (user errors, which pass through unchanged).
- With `@Ai.DecisionSpec` in `opraying/effect@0.3.12`, `AgentAiDecision.language_model_decision_model_layer()` can be used from MoonBit end to end: `spec.decide(input).provide_layer(language_model_decision_model_layer())`.

## 0.3.0

- **Depends on `opraying/effect@0.3.11`**, which binds `effect/ai/DecisionModel`. `AgentAiDecision.language_model_decision_model_layer` now provides `@Ai.DecisionModel` (it was `NoEnv`), so it satisfies `@Ai.HasDecisionModel` (`@Ai.decision_model_decide`). `NoEnv` layer outputs went from 9 to 8, and every one left is an upstream `Layer<never, …>`.
- **`effect-cf` errors are typed.** `Data.TaggedError` classes that exist only in `.d.mts` (`StorageOperationError`, `InvalidAlarmRefError`, `InvalidAlarmPayloadError`, `InvalidRepeatEveryError`, `InvalidScheduleConfigurationError`, …) become suberrors in the lowest package whose channels name them. `DurableObjectAlarmError` is expanded. 179 suberrors in total. 251 of 255 error unions are fully typed; the remaining members are TypeScript type parameters (user errors pass through unchanged) and `effect`'s `TimeoutError`.
- **`RunEvent`** gains `ModelStarted`, `ToolCallDeclared`, `ToolProgress`, `BudgetWarning`, `CompactionPerformed`, `AgentUpdate`, and `Subagent(kind~, …)` (all seven `Subagent*` events). `Other` now carries only events this version does not model.
- **`RunUsage.cost_microusd` is `Int64`** (it was `Int`, which wrapped above about $2,100).
- Source-breaking vs 0.2.0 (new enum variants, `Int64` cost, the layer output type): released as 0.3.0.

## 0.2.0

- **No generated public API fails with `UpstreamError` any more (92 → 0).** Error channels that name a type alias (`ThreadError = ThreadNotFound | …`), or a schema union (`typeof ClientObserveHostFailure.Type`), are expanded from the upstream `.d.mts` files. They decode into the member suberrors: `Store::record_history` now fails with `ThreadNotFound`, for example. 171 suberrors in total (up from 154). 246 of 256 error unions are fully typed; the other 10 include `effect-cf` `Data.TaggedError` classes, which this module does not bind.
- **Layer outputs**: `NoEnv` went from 22 to 9, and the 9 left are upstream `Layer<never, …>` or the unbound `DecisionModel`. Toolkit `HandlersFor<…>` / `Handler<…>` layers (`context_tools_layer`, `memory_notes_layer`, `browser_use_layer`, …) provide `@Ai.ToolHandlers` and satisfy `ToolAgent::run`. `CloudflareBootstrapServices` and `Exclude<…>` outputs list their services.
- **`Agent::stream` / `ToolAgent::stream`** return `@Stream.Stream[RunEvent, Error, R]`, a MoonBit sum type over the upstream `RunEvent` union.
- **`@AgentTesting.scripted_tool_layer(turns, handlers~)`** and `ScriptedToolEnv`: offline tool-using runs. A test runs a MoonBit tool handler end to end.
- Inference cases 99 (generated toolkit layer satisfies `HasToolHandlers`).
- Source-breaking vs 0.1.0: functions that returned `@Effect.UpstreamError` now return `Error` or a specific suberror, and several layer output types changed. Released as 0.2.0.

## 0.1.0

First release of `opraying/agent`: typed MoonBit bindings for `@yielded/agent@0.1.0-beta.192` and its storage, platform, review, and testing packages, on `opraying/effect@0.3.10`.

- **Define and run agents from MoonBit.** `@Agent.Agent::new(id, input~, output~, instructions~)` returns an `Agent[In, Out]` typed by its `@Schema` schemas. `Agent::run(input, thread_id?, turn_allowance?, tool_call_allowance?)` returns an `Effect[RunResult[Out], Error, R]` where `R : HasLanguageModel + HasProviderName + HasModelName + HasThreadHistory`. `ToolAgent` adds `toolkit~` and `HasToolHandlers`. The generated `make` / `runtime_run` take opaque option handles that MoonBit cannot construct.
- **`@AgentTesting.scripted_layer(turns)`** gives a deterministic offline model built from `ScriptedTurn` values (`Text`, `Output(Json)`, `ToolCall`, `Fail`). It also provides provider/model names and in-memory threads. `ScriptedModel::remaining` and `assert_exhausted` are included.
- **Correct service keys.** 79 of 134 generated `service_id` / `reference_id` strings did not match the runtime tag. Every service affected (`Store`, `ThreadHistory`, …) died with "Service not found". The IR now follows rolldown chunk re-exports and recognises class-extends and effect-cf `Tag` declarations. `scripts/check-service-keys.mjs` (CI) checks all 155 keys against the live modules.
- **Typed errors.** Upstream `Schema.TaggedErrorClass` errors are generated as suberrors with typed fields plus `message` and `raw`, 154 in total across 9 packages. No-op error decoders went from 168 to 0.
- **Typed layer environments.** A layer whose provided service lives in another package now names it, following package layering, instead of falling back to `NoEnv`. `NoEnv` outputs went from 74 to 22, and the remaining ones are upstream `never` or Toolkit handler outputs.
- `cloudflare:workers` / `cloudflare:workflows` are stubbed for the Node-side checkers (`scripts/workerd-stub.mjs`).
- Generated `*.generated.mbt` files are not tracked in git. `ci.sh` regenerates them, `.moonignore` ships them, and the API baseline is discovered at `mbt-platforms/api-baselines/agent/<version>`.

