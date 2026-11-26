// Typed MoonBit view of Yielded Agent (`@yielded/agent` and the storage,
// platform, review, and testing packages). MoonBit compiles to JS. The
// runtime is those npm packages plus `effect` (v4) through `opraying/effect`.
// `@yielded/ui` is not part of this module. `puppeteer-core` stays inside
// the Cloudflare browser host.

name = "opraying/agent"

version = "0.3.6"

repository = "https://github.com/opraying/mbt-agent"

readme = "README.md"

license = "Apache-2.0"

keywords = [
  "agent",
  "effect",
  "yielded",
  "typescript",
  "js",
  "ffi",
  "moonbit",
]

preferred_target = "js"

supported_targets = "js"

description = "Yielded Agent for MoonBit: typed Effect services over @yielded/agent, without the React UI"

import {
  "opraying/effect@0.3.12",
  "moonbitlang/async@0.22.10",
}
