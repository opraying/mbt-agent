// MoonBit package map for published `@yielded/*` libraries.
//
// Not mapped (deliberately):
// - `@yielded/ui` — React conversation components. Not a MoonBit port.
// - `@yielded/agent-pr-review-action` — unpublished GitHub Action wrapper.
// - `puppeteer-core` — runtime of `@yielded/agent-platform-cloudflare` browser
//   modules (`puppeteer-core/lib/esm/puppeteer/puppeteer-core-browser.js`).
//   Page/Browser/Frame stay inside that JS module. MoonBit binds the Effect
//   services the package exports. A separate `opraying/puppeteer` package is
//   not a prerequisite.
// - `alchemy` — deploy tool of the upstream monorepo (`alchemy.run.ts`), not a
//   library import of these packages. Use existing `opraying/alchemy`.
// - `effect` / `@effect/*` — existing `opraying/effect@0.3.11` (npm `effect@4.1.5`).

export const YIELDED_PACKAGES = {
  "@yielded/agent": { pkg: "Agent", layer: 10 },
  "@yielded/agent-storage-sql": { pkg: "AgentStorageSql", layer: 11 },
  "@yielded/agent-ai-decision": { pkg: "AgentAiDecision", layer: 12 },
  "@yielded/agent-pr-review": { pkg: "AgentPrReview", layer: 12 },
  "@yielded/agent-storage-cloudflare": { pkg: "AgentStorageCloudflare", layer: 12 },
  "@yielded/agent-storage-memory": { pkg: "AgentStorageMemory", layer: 12 },
  "@yielded/agent-storage-postgres": { pkg: "AgentStoragePostgres", layer: 12 },
  "@yielded/agent-storage-sqlite": { pkg: "AgentStorageSqlite", layer: 12 },
  "@yielded/agent-testing": { pkg: "AgentTesting", layer: 12 },
  "@yielded/agent-platform-cloudflare": { pkg: "AgentPlatformCloudflare", layer: 13 },
  "@yielded/agent-platform-node": { pkg: "AgentPlatformNode", layer: 13 },
}

export const AGENT_PACKAGE_NAMES = Object.values(YIELDED_PACKAGES)
  .map((info) => info.pkg)
  .sort()

export const SKIP_YIELDED_DIRS = new Set(["ui"])
