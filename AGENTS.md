# agent (`mbt-agent`)

Yielded Agent (`@yielded/agent@0.1.0-beta.192` and sibling packages, no UI) for MoonBit: `opraying/agent`, built on `opraying/effect@0.3.12`. MoonBit compiles **to JS**. A service or layer is the JavaScript object itself with phantom `Effect` parameters. There is no second runtime and no generated `.ts`/`.js` glue.

Sibling conventions follow `mbt-effect` / `mbt-alchemy`.

## Layout

| Path | Role |
| --- | --- |
| `internal/ffi/ffi.mbt` | Shared `extern "js"` helpers (module-private). Marshaling calls npm `effect` |
| `Agent/` | Generated bindings of `@yielded/agent` export subpaths, plus the hand-written `agent.mbt` overlay (typed `Agent[In, Out]` / `ToolAgent[In, Out]`, `run`, `stream` → `RunEvent`) |
| `AgentStorage*/`, `AgentPlatform*/`, `AgentAiDecision/`, `AgentPrReview/`, `AgentTesting/` | Generated bindings of the other published `@yielded/agent-*` packages. `AgentTesting/scripted.mbt` is a hand-written overlay (`scripted_layer`, `scripted_tool_layer`, `ScriptedTurn`) |
| `examples/` | `app/` (in-memory layer), `greeter/` (typed agent run on a scripted model), and `module/` (`.d.ts` consumer) |
| `tests/` | Schema/service derive fixtures, inference matrix, `infer-env` |
| `scripts/` | `agent-build.sh`, `ci.sh`, `check-tree.sh`, `pack-sdk.sh`, `test-sdk-consumer.sh`, `new-app.sh`, `api-snapshot.sh`, `abi.mjs`, `check-extern-abi.mjs`, `tsrs-ir.mjs`, `gen-agent.mjs`, `agent-manifest.mjs`, `effect-manifest.mjs` (Effect type map only), `gen-schema.mjs`, `gen-service.mjs`, `gen-dts.mjs`, `infer-env.mjs`, `check-*.mjs`, `TRANSLATOR.md` |

## Invariants

- **No generated TypeScript or JavaScript, ever.** `check-tree.sh` and `ci.sh` fail on any stray `.ts`/`.js`/`.mts`/`.cjs` outside `examples/module/consumer.ts`.
- **Do not bind `@yielded/ui`.** It is a React component package and is not installed.
- **Do not bind `puppeteer-core` as a MoonBit package.** It is imported only by `@yielded/agent-platform-cloudflare` from `puppeteer-core/lib/esm/puppeteer/puppeteer-core-browser.js`. Page, Browser, and Frame stay inside that module. MoonBit binds the Effect services that package exports. npm `puppeteer-core` is installed so those modules resolve at runtime.
- **Do not re-port `effect` or `alchemy`.** `Effect` / `Layer` / `Schema` come from `opraying/effect`. Alchemy is the upstream deploy tool, not a library import of these packages; use `opraying/alchemy` when an app deploys.
- **Discovery uses `package.json` `exports`.** Hashed rolldown chunks (`dist/*-Hash.d.mts`) are not modules. `#module` specifiers are the export subpaths (`@yielded/agent/in-memory`).
- **Generated bindings are not tracked.** `**/*.generated.mbt` is git-ignored (same policy as `mbt-alchemy` / `opraying/js`); `ci.sh` step 1 regenerates them and `.moonignore` ships them.
- **Service keys come from the runtime.** `service_id` / `reference_id` must equal the upstream tag's `.key` (rolldown chunks are followed; class-extends `Context.Service()("key")` and effect-cf `Tag()(id)` forms are recognised). `scripts/check-service-keys.mjs` (ci step 1d2) imports every module and fails on a mismatch. A wrong key type-checks and dies with "Service not found".
- **Type aliases are expanded.** Type-only exports are not in the IR, so `gen-agent.mjs` reads non-generic `type X = A | B` aliases and `declare const X: Schema.Union<[…]>` from the upstream `.d.mts` files. They are expanded in error channels (`ThreadError`, `typeof HostFailure.Type`) and layer outputs (`CloudflareBootstrapServices`, `Exclude<…>`). A toolkit `HandlersFor<…>` / `Handler<…>` layer output is `@Ai.ToolHandlers`.
- **Upstream tagged errors are suberrors.** `Schema.TaggedErrorClass` exports become `pub(all) suberror X { X(fields..., message~, raw~) }` in `<Pkg>/errors.generated.mbt` and are registered as decoders; no generated effect keeps a no-op error decoder.
- **Hand-written overlays** carry `/// - **Overlay**:` and per-fn `- **Upstream**:` / `- **Extension**:` records and a runtime test (`node scripts/check-mbt-idioms.mjs`).
- **Handles are `#external` types.** `@ffi.Js` never appears in a public `*.mbti`.
- **`#module` is only for callable exports.** Constant `Layer` values and peer-importing modules (`effect-cf`, and any module whose import graph leaves its dependency list) use lazy `import()`.
- **JS ABI rules** live in `scripts/abi.mjs` and are enforced by `scripts/check-extern-abi.mjs`.
- **Single-process checking.** `agent-build.sh check` is one `moon check --deny-warn --target js`.
- **No machine-local paths.** Tools come from `PATH` and `MOON_HOME` / `HERMESC` / `API_BASELINE_DIR`.

## Forced recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Regenerate one package after a generator or manifest edit | `./scripts/agent-build.sh generate <Pkg> --with-deps` then `./scripts/agent-build.sh check` | `for p in …; generate $p`; `ci.sh` |
| R2 | Regenerate all checked-in generated files | `./scripts/agent-build.sh generate` then `./scripts/agent-build.sh check` | deleting `_build/tsrs-ir.json` first |
| R3 | Whole-module 0-warning check after any `.mbt` edit | `./scripts/agent-build.sh check` | per-package `moon check` loop |
| R4 | Runtime tests (debug and release) | `./scripts/agent-build.sh test` / `./scripts/agent-build.sh test --release` | — |
| R5 | Tree, ABI, ref-default, inference, and parity | `./scripts/check-tree.sh` + `./scripts/agent-build.sh extern-abi` + `ref-defaults` + `inference` + `parity --check` | skipping `--check` |
| R6 | Full CI gate (**once** at the end) | `./scripts/ci.sh` | running `ci.sh` per file save |
| R7 | Consumer SDK tarball and workspace consumer smoke | `./scripts/agent-build.sh pack --check` and `./scripts/test-sdk-consumer.sh` | packing without `--check` |
| R14 | Force regeneration bypassing `_build/tsrs-ir.json` | `./scripts/agent-build.sh generate --force` | `rm -rf _build` |
| R15 | Refresh `/// @schema` or `/// @service` / `/// @env` derived files | `./scripts/agent-build.sh gen-schema <dir>` / `gen-service <dir>` | a full `gen-agent` run |

## Emitter and performance guardrails

- **Write-if-changed**: `gen-agent.mjs`, `gen-schema.mjs`, and `gen-service.mjs` compare formatted `.mbt` text and skip unchanged writes so warm `moon check` stays incremental.
- **IR cache**: `tsrs-ir.mjs` caches `_build/tsrs-ir.json` (schema 10). Pass `--force` (R14) rather than deleting `_build/`.
- **Regression check**: After modifying build or generator scripts, run `../../mbt-platforms/verify-script-ux.sh` and `../../mbt-platforms/bench-platforms.py --only agent`.