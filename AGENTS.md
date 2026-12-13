# agent (`mbt-agent`)

Yielded Agent (`@yielded/agent` and sibling packages, no UI) for MoonBit (`opraying/agent`, `js` target) built on `opraying/effect`. Services and layers are the JavaScript objects themselves with phantom `Effect` parameters; no second runtime and no generated `.ts`/`.js` glue.

## Layout

| Path | Role |
| --- | --- |
| `internal/ffi/ffi.mbt` | Shared module-private `extern "js"` helpers |
| `Agent/`, `AgentPlatformCloudflare/`, `AgentTesting/` | Generated bindings + primary hand-written overlays (`agent.mbt`, `durable.mbt`, `scripted.mbt`, etc.) |
| `AgentStorage*/`, `AgentPlatform*/`, `AgentAiDecision/`, `AgentPrReview/` | Generated packages (`<Pkg>/*.generated.mbt` symlinks into `generated/<Pkg>/`) |
| `generated/` | `opraying/mbt-generated` submodule (branch `agent`); `<Pkg>/*.generated.mbt` are tracked relative symlinks |
| `examples/`, `tests/` | `examples/{app,greeter,travel-planner,module}`; `tests/` (derive, inference, `infer-env`) |
| `scripts/` | `agent-build.sh`, `ci.sh`, `check-tree.sh`, `gen-agent.mjs`, `agent-manifest.mjs`, `tsrs-ir.mjs`, `abi.mjs`, `check-extern-abi.mjs`, `check-service-keys.mjs`, `gen-dts.mjs`, `pack-sdk.sh`, `TRANSLATOR.md` |
| `BUILD.md`, `README.md` | Build/generate cookbook and human introduction |

## Invariants

- **Generated bindings**: Stubs live in the `generated/` submodule (`opraying/mbt-generated`, branch `agent`) and are linked as tracked `<Pkg>/*.generated.mbt` symlinks. Never edit generated files by hand; after regenerating, commit inside `generated/` and bump the submodule pointer.
- **No generated TypeScript or JavaScript, ever**: `check-tree.sh` and `ci.sh` fail on stray `.ts`/`.js`/`.mts`/`.cjs` outside `examples/module/consumer.ts`.
- **Scope boundaries**: Do not bind `@yielded/ui`, do not bind `puppeteer-core` as a MoonBit package, and do not re-port `effect` or `alchemy` (import `opraying/effect`; deploy via `opraying/alchemy`). Discovery uses `package.json` `exports` (never hashed rolldown chunks).
- **Service keys, aliases & errors**: `service_id`/`reference_id` must match runtime `.key` (`scripts/check-service-keys.mjs`). Expand type aliases in error channels and layer outputs; `Schema.TaggedErrorClass` exports become `pub(all) suberror` decoders in `errors.generated.mbt`.
- **Handles, `#module`, overlays & JS ABI**: Handles are `#external` (`@ffi.Js` never in public `*.mbti`); `#module` is only for callable exports (constant `Layer`s and peer-importing modules use lazy `import()`); overlays carry `/// - **Overlay**:` + provenance tags (`check-mbt-idioms.mjs`); JS ABI enforced by `scripts/check-extern-abi.mjs`.
- **ESM import & bundler hygiene (bundled + direct Node/Bun)**: Bind callable functions from required `effect/*` and `@yielded/agent/*` subpaths with static `#module("<subpath>")` named imports so both bundlers (Rolldown/Vite/esbuild tree-shaking) and direct unbundled Node/Bun avoid namespace pinning (`[INEFFECTIVE_DYNAMIC_IMPORT]`) and async overhead; never mix `effect/Effect`, `effect/Layer`, `effect/Schema`, or `effect/Stream` callable helpers into `Promise.all([import(...), ...])`. Reserve dynamic `import()` strictly for optional platform/testing peer deps (`@yielded/agent-platform-*`, `@yielded/agent-testing/*`) and non-callable constant/`new Class()` exports (`Model.ProviderName`, `RunEvent`, `*.layer*`). Keep top-level `internal/ffi` caches lazy (`Ref[T?] = { val: None }`).
- **Single-process checking & loop bans**: Always run `./scripts/agent-build.sh check` (one `moon check --deny-warn --target js`). Never loop `for p in ...; moon check "$p"` or `generate "$p"`, never `rm -rf _build` first, and never run `ci.sh` per file save.
- **No machine-local paths or credentials**: Resolve tools via `PATH`, `MOON_HOME`, `HERMESC`, and `API_BASELINE_DIR`.

## Forced Recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Regenerate one package after generator/manifest edit | `./scripts/agent-build.sh generate <Pkg> --with-deps` then `./scripts/agent-build.sh check` | `for p in ...; generate $p`; `ci.sh` |
| R2 | Regenerate all generated files | `./scripts/agent-build.sh generate` then `./scripts/agent-build.sh check` | deleting `_build/tsrs-ir.json` first |
| R3 | Whole-module 0-warning check after `.mbt` edit | `./scripts/agent-build.sh check` | per-package `moon check` loop |
| R4 | Runtime tests (debug and release) | `./scripts/agent-build.sh test` / `./scripts/agent-build.sh test --release` | — |
| R5 | Tree, ABI, ref-default, inference & parity invariants | `./scripts/check-tree.sh` + `./scripts/agent-build.sh extern-abi` + `ref-defaults` + `inference` + `parity --check` | skipping `--check` |
| R6 | Full CI gate (**once** at end) | `./scripts/ci.sh` | running `ci.sh` per save |
| R7 | Consumer SDK tarball & workspace consumer smoke | `./scripts/agent-build.sh pack --check` and `./scripts/test-sdk-consumer.sh` | packing without `--check` |
| R14 | Force regeneration bypassing `_build/tsrs-ir.json` | `./scripts/agent-build.sh generate --force` | `rm -rf _build` |
| R15 | Refresh one upstream package | `./scripts/agent-build.sh generate <Pkg>` | full `gen-agent` run |

## Guardrails

- **Write-if-changed**: `gen-agent.mjs` compares formatted `.mbt` text, writes into `generated/<Pkg>/` only on change, and preserves `<Pkg>/*.generated.mbt` symlinks so warm `moon check` stays incremental.
- **moonfmt is canonical**: `agent-build.sh generate` ends with `scripts/check-fmt.sh write`, so `generated/**/*.generated.mbt` and every `moon.pkg` it rewrites are moonfmt output; `check-fmt.sh` (CI step 1c2) checks them too.
- **IR cache**: `tsrs-ir.mjs` caches `_build/tsrs-ir.json`; pass `--force` (`R14`) rather than deleting `_build/`.
- **Regression check**: After modifying build or generator scripts, run `../../mbt-platforms/verify-script-ux.sh` and `../../mbt-platforms/bench-platforms.py --only agent`.

## Workspace, Temp Artifacts & Release

- **Shared external workspace (`mbt-workspace`)**: Develop, check, and test this repo as a member of the shared external workspace (`source "$HOME/.cache/mbt/workspaces/core/env.sh"`, initialized via `mbt-workspace ws init`) so all 32 `opraying/*` modules and consumers share one external `_build/` + `ccache`. Do not create or commit in-repo `_build/`, `.mooncakes/`, or `moon.work` (`mbt-workspace ws hygiene` enforces zero in-repo build artifacts); committed `moon.mod` keeps registry version pins only (never `path =` or machine-local paths).
- **Project-local temp & verification artifacts (`scratchpad/`)**: Place all agent-generated temporary files, verification logs, screenshots, recordings, and one-off scripts inside this repo's gitignored & `.moonignore`d `scratchpad/` directory — **never** write to `/tmp`, `$TMPDIR`, or `$HOME`. Never import from or commit `scratchpad/`.
- **Zero-bump daily dev & milestone releases**: Do **not** manually bump `version` in `moon.mod`, edit `pub fn version()`, tag `v*`, or run `moon publish` after edits. Use Conventional Commits (`feat:`, `fix:`, `feat!:` / `BREAKING CHANGE:` for public API removals or signature changes, `docs:`/`test:`/`chore:` for non-release commits) and keep `pkg.generated.mbti` synced (`moon info`). Versioning (`0.x`: breaking → minor, feat/fix → patch), `CHANGELOG.md`, downstream `moon work sync` pins, isolated `MOON_WORK=off` registry gate + `ci package-audit`, consumer acceptance (`holt`, `verx-studio`, `design-studio`), and publishing are automated at milestones via `mbt-workspace` (`milestone plan` → `milestone run` → `milestone remote`; see `mbt-workspace/RELEASE_FLOW.md`).
