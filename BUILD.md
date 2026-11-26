# Build, Generate & DX Guide (`opraying/agent`)

How to check, test, generate bindings, and package consumer SDKs for `opraying/agent`.
Invariants live in [`AGENTS.md`](AGENTS.md). The generator contract lives in [`scripts/TRANSLATOR.md`](scripts/TRANSLATOR.md).

## 1. Prerequisites

- MoonBit toolchain (`moon` / `moonc` v0.10.22) and Node.js or Bun.
- npm: `@yielded/agent*@0.1.0-beta.192` (not `@yielded/ui`), `effect@4.1.5`, `puppeteer-core@24.29.0`, `effect-cf@0.59.0`, `@effect/*@4.1.5`, `tsrs`, `typescript`, `rolldown`.
- `opraying/effect@0.3.12` and `moonbitlang/async@0.22.10` resolve through the registry in `MOON_HOME`.

```bash
./scripts/agent-build.sh setup
```

`moon.mod` sets `preferred_target = "js"`. Every script passes `--target js`.

## 2. Unified CLI and forced recipes

| Command | Role |
| --- | --- |
| `./scripts/agent-build.sh setup` | Install npm dependencies (`bun install --ignore-scripts`, npm fallback). |
| `./scripts/agent-build.sh generate [Pkg ...] [--with-deps] [-j N] [--force] [--check]` | Regenerate `*.generated.mbt` (`gen-agent` + `gen-schema` + `gen-service`). |
| `./scripts/agent-build.sh check [Pkg ...]` | One `moon check --deny-warn --target js`. |
| `./scripts/agent-build.sh test [args...]` | `moon test --target js`. |
| `./scripts/agent-build.sh build <path>` / `run <path>` | `moon build` / `moon run` with `--target js`. |
| `./scripts/agent-build.sh pack [--generate] [--check]` | Stage `_release/agent-<version>.tar.gz`. |
| `./scripts/agent-build.sh extern-abi` | Lint `extern "js"` signatures. |
| `./scripts/agent-build.sh ref-defaults` | Check `UpstreamReference` defaults against live modules. |
| `./scripts/agent-build.sh inference` | Type-inference matrix over `opraying/effect`. |
| `./scripts/agent-build.sh infer-env` / `check-infer-env` | Capability bounds. |
| `./scripts/agent-build.sh gen-schema <dir>` / `gen-service <dir>` | `/// @schema` and `/// @service` / `/// @env`. |
| `./scripts/agent-build.sh example` | `examples/app` output diff and `examples/module` `tsc`. |
| `./scripts/agent-build.sh hermes` | Neutral IIFE of `examples/app`, then Hermes bytecode when `hermesc` exists. |
| `./scripts/agent-build.sh parity [--check]` | Export-name coverage of `@yielded/*` against generated files. |
| `./scripts/agent-build.sh publish-check` | Tree, ABI, freshness, 0-warning check, `.moonignore` archive. |

| # | Situation | Command |
| --- | --- | --- |
| **R1** | One package after a generator edit | `./scripts/agent-build.sh generate <Pkg> --with-deps` then `check` |
| **R2** | All generated files | `./scripts/agent-build.sh generate` then `check` |
| **R3** | 0-warning check | `./scripts/agent-build.sh check` |
| **R4** | Runtime tests | `./scripts/agent-build.sh test` or `test --release` |
| **R5** | Tree, ABI, ref-defaults, inference, parity | `./scripts/check-tree.sh` and `extern-abi`, `ref-defaults`, `inference`, `parity --check` |
| **R6** | Full gate, once | `./scripts/ci.sh` |
| **R7** | Consumer tarball | `./scripts/agent-build.sh pack --check` and `./scripts/test-sdk-consumer.sh` |
| **R8** | `R` bounds in application code | `./scripts/agent-build.sh infer-env --prune --structs [dir]` |
| **R9** | Examples or `gen-dts.mjs` | `./scripts/agent-build.sh example` |
| **R10** | Bundle host globals / Hermes | `./scripts/agent-build.sh hermes` |
| **R11** | Public API diff | `./scripts/api-snapshot.sh diff` |
| **R14** | Bypass the IR cache | `./scripts/agent-build.sh generate --force` |
| **R15** | Schema or service derive only | `./scripts/agent-build.sh gen-schema <dir>` / `gen-service <dir>` |

## 3. What is not generated

- `@yielded/ui` (React). Not installed.
- `puppeteer-core`. Installed so `@yielded/agent-platform-cloudflare` can load its browser build. No `Puppeteer/` package.
- `alchemy`. Deploy recipes stay on `opraying/alchemy`.
- `effect` and `@effect/*`. Already `opraying/effect@0.3.12`. `scripts/effect-manifest.mjs` is only the type map the emitter uses when a yielded signature mentions `Effect`, `Layer`, or `Schema`.

Emitters are write-if-changed. Do not hand-edit `*.generated.mbt`.
