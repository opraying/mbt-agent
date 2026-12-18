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

## Workspace & Temporary Files

- **Shared workspace**: Build/test via `source "$HOME/.cache/mbt/workspaces/core/env.sh"` (one shared `_build/` + `ccache`). Never leave in-repo `_build/`, `.mooncakes/`, or `moon.work` (`mbt-workspace ws hygiene --clean`), and keep registry pins only in `moon.mod`.
- **Temp files (`scratchpad/`)**: Put all agent temp files, logs, screenshots, and probes in `scratchpad/` (gitignored & `.moonignore`d) — never `/tmp`, `$TMPDIR`, or `$HOME`. Never commit or import it.
- **Ephemeral workspaces (exception, must expire)**: A non-core workspace is allowed ONLY for an isolated branch override, a custom member subset absent from core, or parallel-session isolation. It MUST be named with task + date (`$HOME/.cache/mbt/workspaces/<task>-<MMDD>` or `scratchpad/<task>-ws-<MMDD>`) and MUST be deleted at task end. Backstop collector: `mbt-workspace ws gc --clean` (default expiry 48h; `core` and `proofs/` are never collected). Unnamed or undated workspaces are garbage by definition.
- **Task-end cleanup contract (proof-only retention)**: A task is NOT done until cleanup runs. Delete every build workspace/directory you created (cache workspaces, trial `*-ws` dirs, in-repo `_build/`, introduced `node_modules/`/`target/`), then run `mbt-workspace ws hygiene --clean`. Retain ONLY acceptance/handoff proof under `scratchpad/proofs/<MMDD>-<task>/`: screenshots of finished pages, trimmed logs for failures/blockers, and a short report — enough for a human to verify the result and continue the work. Limits per proof dir: at most 20 files and 100 MB total (one representative screenshot per page; tail logs and redact secrets). Everything else left in `scratchpad/` becomes garbage. The final reply MUST carry a cleanup line — `Cleanup: deleted <dirs>; proofs retained at <path> (<n> files, <size>)` — no cleanup line means the task is incomplete.
- **Recovery**: Missing/moved repo → re-run `mbt-workspace ws init ...`; isolated branch build → `mbt-workspace ws init --workspace-dir "$HOME/.cache/mbt/workspaces/<branch>" --override <mod>=<dir>`.

## Development & Release Workflow

- **Daily loop**: Load workspace env → edit across repos → run checks/tests → sync `pkg.generated.mbti` (`moon info`) → commit with Conventional Commits (`feat:`, `fix:`, `feat!:`/`BREAKING CHANGE:` for public API changes, `docs:`/`test:`/`chore:` for non-release changes).
- **No manual versioning**: Never bump `moon.mod` `version`, tag `v*`, or run `moon publish` manually; keep `.moonignore` / `.mbtx` prebuilds clean (`mbt-workspace ci package-audit`).
- **Milestones**: Versioning, `CHANGELOG.md`, `moon work sync` pins, `MOON_WORK=off` gating, consumer acceptance, and publishing are automated in `mbt-workspace` (`milestone plan` → `run` → `remote`; see `mbt-workspace/RELEASE_FLOW.md`).
