# Changelog

## 0.1.0

First release of `opraying/agent`: typed MoonBit bindings for `@yielded/agent@0.1.0-beta.192` and its storage, platform, review, and testing packages, on `opraying/effect@0.3.10`.

- **Define and run agents from MoonBit.** `@Agent.Agent::new(id, input~, output~, instructions~)` returns an `Agent[In, Out]` typed by its `@Schema` schemas. `Agent::run(input, thread_id?, turn_allowance?, tool_call_allowance?)` returns an `Effect[RunResult[Out], Error, R]` where `R : HasLanguageModel + HasProviderName + HasModelName + HasThreadHistory`. `ToolAgent` adds `toolkit~` and `HasToolHandlers`. The generated `make` / `runtime_run` take opaque option handles that MoonBit cannot construct.
- **`@AgentTesting.scripted_layer(turns)`** gives a deterministic offline model built from `ScriptedTurn` values (`Text`, `Output(Json)`, `ToolCall`, `Fail`). It also provides provider/model names and in-memory threads. `ScriptedModel::remaining` and `assert_exhausted` are included.
- **Correct service keys.** 79 of 134 generated `service_id` / `reference_id` strings did not match the runtime tag. Every service affected (`Store`, `ThreadHistory`, …) died with "Service not found". The IR now follows rolldown chunk re-exports and recognises class-extends and effect-cf `Tag` declarations. `scripts/check-service-keys.mjs` (CI) checks all 155 keys against the live modules.
- **Typed errors.** Upstream `Schema.TaggedErrorClass` errors are generated as suberrors with typed fields plus `message` and `raw`, 154 in total across 9 packages. No-op error decoders went from 168 to 0.
- **Typed layer environments.** A layer whose provided service lives in another package now names it, following package layering, instead of falling back to `NoEnv`. `NoEnv` outputs went from 74 to 22, and the remaining ones are upstream `never` or Toolkit handler outputs.
- `cloudflare:workers` / `cloudflare:workflows` are stubbed for the Node-side checkers (`scripts/workerd-stub.mjs`).
- Generated `*.generated.mbt` files are not tracked in git. `ci.sh` regenerates them, `.moonignore` ships them, and the API baseline is discovered at `mbt-platforms/api-baselines/agent/<version>`.
