# Translator contract (`opraying/agent`)

`scripts/gen-agent.mjs` emits MoonBit bindings for published `@yielded/*` packages. It reuses the Effect semantic emitter (`scripts/effect-manifest.mjs` maps `Effect` / `Layer` / `Schema` / services onto `opraying/effect`) and the JS ABI in `scripts/abi.mjs`.

No emitter writes `.ts` or `.js` into the repository.

## Source of truth

| Concern | Input |
| --- | --- |
| Public modules | `node_modules/@yielded/*/package.json` `exports` (types `.d.mts`, default `.mjs`) |
| Not modules | Hashed rolldown chunks `dist/*-<hash>.d.mts`, `src/internal/**`, `@yielded/ui` |
| IR | `scripts/tsrs-ir.mjs` schema 9, cache `_build/tsrs-ir.json` |
| Package map | `scripts/agent-manifest.mjs` |
| Effect types | `scripts/effect-manifest.mjs` + dependency `opraying/effect@0.3.10` |
| ABI | `scripts/abi.mjs`, `internal/ffi/ffi.mbt`, `scripts/check-extern-abi.mjs` |

## Can / Cannot / Not yet

| Bucket | Status | Details |
| --- | --- | --- |
| `@yielded/agent` and 10 sibling libraries | Can | One MoonBit package per npm package. Subpath exports become `*.generated.mbt` files. |
| `Effect` / `Layer` / `Schema` / `Context.Service` in those signatures | Can | Mapped to `opraying/effect`, not re-emitted. |
| `@yielded/ui` | Not in this module | React + Tailwind conversation components. |
| `puppeteer-core` | Not a MoonBit package | Runtime import of the Cloudflare browser host. Opaque if a signature mentions `Page` / `Browser` / `Frame`. |
| `alchemy` | Not a dependency | Upstream `alchemy.run.ts` only. Apps use `opraying/alchemy`. |
| Constant `Layer` exports and peer-dep modules (`effect-cf`) | Can | Lazy `import()`, same rule as `@effect/*`. |
| Callable exports, services, layers | Can | Static `#module("<export-subpath>")` for functions. Constant `Layer` values use lazy `import()`. |
| Schema object exports (`Schema.Class`, `Literals`, …) | Not yet | `#module` can only call a function. A schema const is not called. Counted separately from the parity floor. |

## Write-if-changed

`gen-agent.mjs` formats with `moonfmt` and writes a file only when the text differs.
