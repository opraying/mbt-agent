#!/usr/bin/env node
// Derive Effect service tags, capability traits, accessors, layer builders,
// closure forwarding helpers, and environment capability impls (.mbt -> .mbt).
//
// Mark a concrete service struct with a "/// @service id=\"...\"" doc line:
//
//   /// @service id="app/UserRepo"
//   pub(all) struct UserRepo {
//     find : (Int32) -> @Effect.Effect[User, UserError, @Effect.NoEnv]
//   }
//
// Mark an environment proof bundle struct with "/// @env":
//
//   /// @env
//   pub(all) struct AppDeps {
//     repo : @Effect.Provided[UserRepo]
//     fs : @Effect.Provided[@FileSystem.FileSystem]
//   }
//
// and this writes <package>/services.generated.mbt.
//
// Usage: gen-service.mjs <package-dir> [--check]
import { spawnSync } from "node:child_process"
import { existsSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join, resolve } from "node:path"

const args = process.argv.slice(2)
const check = args.includes("--check")
const pkgDir = args.find((a) => !a.startsWith("--"))
if (!pkgDir) {
  console.error("usage: gen-service.mjs <package-dir> [--check]")
  process.exit(2)
}
const fail = (message) => {
  console.error("gen-service: " + message)
  process.exit(1)
}
const outFile = join(pkgDir, "services.generated.mbt")
const pkgPath = join(pkgDir, "moon.pkg")
if (!existsSync(pkgPath)) fail("missing " + pkgPath)
const pkgText = readFileSync(pkgPath, "utf8")
if (!/"[^"]*\/Effect"/.test(pkgText)) {
  fail(pkgDir + "/moon.pkg must import the Effect package (\"opraying/effect/Effect\")")
}

const snake = (s) =>
  s
    .replace(/([A-Z]+)([A-Z][a-z])/g, "$1_$2")
    .replace(/([a-z0-9])([A-Z])/g, "$1_$2")
    .toLowerCase()

// MoonBit keywords, future-reserved identifiers, and prelude names (kept aligned with scripts/gen-effect.mjs).
const RESERVED_IDENT = new Set([
  "type", "match", "loop", "fn", "let", "mut", "if", "else", "for", "while",
  "in", "is", "as", "pub", "priv", "enum", "struct", "trait", "impl", "with",
  "raise", "try", "catch", "async", "test", "const", "return", "break",
  "continue", "guard", "defer", "self", "local", "resume", "declare",
  "extern", "module", "method", "open", "sealed", "abstract", "derive",
  "noraise", "using", "include", "namespace",
  "ref", "use", "where", "import", "export", "default", "class", "interface",
  "void", "null", "undefined", "typeof", "instanceof", "new", "delete",
  "yield", "await", "static", "super", "this", "true", "false", "do",
  "switch", "case", "finally", "throw", "var", "function", "package",
  "implements", "protected", "public", "private", "alias", "typealias",
  "traitalias", "fnalias", "suberror", "view", "bench", "main", "init",
  "isnot", "not", "and", "or", "xor", "lsl", "lsr", "asr", "land", "lor",
  "lxor", "shl", "shr", "final", "unsafe", "mod", "throws", "extends",
  "virtual", "override", "synchronized", "volatile", "transient", "debugger",
  "native", "become", "box", "macro", "dyn", "move", "operator",
  "constructor", "assert",
  "ignore", "lazy", "opaque", "rec", "inline", "readonly",
])

const safeIdent = (s) => (RESERVED_IDENT.has(s) ? s + "_" : s)

const escapeRe = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")

function splitTop(src) {
  const out = []
  let depth = 0
  let cur = ""
  for (const ch of src) {
    if ("([{".includes(ch)) depth++
    else if (")]}".includes(ch)) depth--
    if (ch === "," && depth === 0) {
      if (cur.trim()) out.push(cur.trim())
      cur = ""
    } else {
      cur += ch
    }
  }
  if (cur.trim()) out.push(cur.trim())
  return out
}

function findTopArrow(src) {
  let depth = 0
  for (let i = 0; i < src.length - 1; i++) {
    const ch = src[i]
    if ("([{".includes(ch)) depth++
    else if (")]}".includes(ch)) depth--
    else if (depth === 0 && ch === "-" && src[i + 1] === ">") return i
  }
  return -1
}

function findModRoot(startDir) {
  let cur = resolve(startDir)
  for (let i = 0; i < 16; i++) {
    if (existsSync(join(cur, "moon.mod.json"))) return cur
    const parent = dirname(cur)
    if (parent === cur) break
    cur = parent
  }
  return resolve(startDir)
}

const modRoot = findModRoot(pkgDir)
let modName = ""
try {
  const modJson = JSON.parse(readFileSync(join(modRoot, "moon.mod.json"), "utf8"))
  if (typeof modJson?.name === "string") modName = modJson.name
} catch {}

// Parse `import { "pkg/path", "pkg/path" as alias, ... }` from moon.pkg (non-test imports).
function parsePkgImports(src) {
  const map = new Map()
  const blockRe = /import\s*\{([\s\S]*?)\}(?:\s*for\s*"([^"]+)")?/g
  let bm
  while ((bm = blockRe.exec(src))) {
    if (bm[2] && bm[2] !== "main") continue
    const entryRe = /"([^"]+)"(?:\s+as\s+@?([A-Za-z0-9_]+))?/g
    let em
    while ((em = entryRe.exec(bm[1]))) {
      const fullPath = em[1]
      const alias = em[2] ?? fullPath.split("/").pop()
      map.set(alias, fullPath)
    }
  }
  return map
}
const pkgImports = parsePkgImports(pkgText)

function resolvePackageDir(pkgAlias) {
  const fullPath = pkgImports.get(pkgAlias)
  if (fullPath) {
    if (modName && fullPath.startsWith(modName + "/")) {
      const sub = fullPath.slice(modName.length + 1)
      const localDir = join(modRoot, sub)
      if (existsSync(localDir)) return localDir
    }
    const cakeDir = join(modRoot, ".mooncakes", fullPath)
    if (existsSync(cakeDir)) return cakeDir
  }
  const direct = join(modRoot, pkgAlias)
  if (existsSync(direct)) return direct
  return undefined
}

// Scan a package directory for `trait Has... { fn ..._cap(Self) -> ...Provided[Svc] }`.
const capCache = new Map()
function findCapabilityInDir(dir, svcName, excludeFile = "") {
  const cacheKey = dir + "::" + svcName + "::" + excludeFile
  if (capCache.has(cacheKey)) return capCache.get(cacheKey)
  if (!dir || !existsSync(dir)) return undefined
  const mbtFiles = readdirSync(dir)
    .filter((f) => f.endsWith(".mbt") && !f.endsWith("_test.mbt") && f !== excludeFile)
    .sort()
  const re = new RegExp(
    "(pub(?:\\(open\\))?\\s+)?trait\\s+(Has[A-Za-z0-9_]+)\\s*\\{\\s*(?:fn\\s+)?([a-z0-9_]+)\\s*\\(\\s*Self\\s*\\)\\s*->\\s*(?:@Effect\\.)?Provided\\[\\s*" +
      escapeRe(svcName) +
      "\\s*,?\\s*\\]\\s*\\}",
  )
  for (const f of mbtFiles) {
    const m = re.exec(readFileSync(join(dir, f), "utf8"))
    if (m) {
      const found = { trait: m[2], method: m[3], isPubTrait: Boolean(m[1]) }
      capCache.set(cacheKey, found)
      return found
    }
  }
  capCache.set(cacheKey, undefined)
  return undefined
}

function parseStructFields(bodyLines, file, structName) {
  const fields = []
  let pending = ""
  let depth = 0
  const flush = () => {
    const cleaned = pending.replace(/,\s*$/, "").trim()
    pending = ""
    depth = 0
    if (!cleaned) return
    const f = /^(priv\s+)?(mut\s+)?(\w+)\s*:\s*([\s\S]+)$/.exec(cleaned)
    if (!f) fail(file + ": cannot read field \"" + cleaned + "\" of " + structName)
    fields.push({
      isPriv: Boolean(f[1]),
      isMut: Boolean(f[2]),
      name: f[3],
      type: f[4].replace(/\s+/g, " ").trim(),
    })
  }
  for (const raw of bodyLines) {
    const line = raw.trim()
    if (!line || line.startsWith("//")) continue
    pending += (pending ? " " : "") + line
    for (const ch of line) {
      if ("([{".includes(ch)) depth++
      else if (")]}".includes(ch)) depth--
    }
    if (depth < 0) fail(file + ": unbalanced brackets in " + structName + " near \"" + line + "\"")
    if (depth === 0 && !/(?:->|:)\s*$/.test(line)) {
      flush()
    }
  }
  if (pending.trim()) {
    if (depth !== 0) fail(file + ": unclosed field type in " + structName + ": " + pending)
    flush()
  }
  return fields
}

function hasTopLevelRaise(src) {
  let depth = 0
  let token = ""
  const flushToken = () => {
    const hit = token === "raise"
    token = ""
    return hit
  }
  for (let i = 0; i < src.length; i++) {
    const ch = src[i]
    if ("([{".includes(ch)) {
      if (depth === 0 && flushToken()) return true
      depth++
    } else if (")]}".includes(ch)) {
      if (depth === 0 && flushToken()) return true
      depth--
    } else if (depth === 0) {
      if (/[A-Za-z0-9_]/.test(ch)) token += ch
      else if (flushToken()) return true
    }
  }
  return depth === 0 && flushToken()
}

function classifyServiceField(typeStr) {
  const t = typeStr.replace(/\s+/g, " ").trim()
  const arrowIdx = findTopArrow(t)
  if (arrowIdx < 0) {
    if (/^(?:@Effect\.Effect|Effect)\[[\s\S]+\]$/.test(t)) {
      return {
        kind: "skip",
        reason: "non-closure Effect value (wrap as () -> @Effect.Effect[...] for forwarding, or read via service accessor)",
      }
    }
    return { kind: "data" }
  }
  const lhs = t.slice(0, arrowIdx).trim()
  const rhs = t.slice(arrowIdx + 2).trim()
  if (!lhs.startsWith("(") || !lhs.endsWith(")")) {
    return { kind: "skip", reason: "unsupported function signature `" + t + "`" }
  }
  if (hasTopLevelRaise(rhs)) {
    return { kind: "skip", reason: "raising closure (return @Effect.Effect[..., @Effect.NoEnv] for forwarding)" }
  }
  const effMatch = /^(?:@Effect\.Effect|Effect)\[([\s\S]+)\]$/.exec(rhs)
  if (!effMatch) {
    return { kind: "skip", reason: "plain function does not return @Effect.Effect[..., @Effect.NoEnv]" }
  }
  const typeArgs = splitTop(effMatch[1])
  if (typeArgs.length !== 3) {
    return { kind: "skip", reason: "unexpected Effect type arity in `" + rhs + "`" }
  }
  const [retA, retE, retR] = typeArgs.map((s) => s.trim())
  if (retR !== "@Effect.NoEnv" && retR !== "NoEnv") {
    return {
      kind: "skip",
      reason: "effect closure requires non-NoEnv environment `" + retR + "` (capture dependencies in layer or read via service accessor)",
    }
  }
  const params = splitTop(lhs.slice(1, -1))
  return { kind: "forward", params, retA, retE }
}

// ---- parse marked declarations -------------------------------------------------
const files = readdirSync(pkgDir)
  .filter((f) => f.endsWith(".mbt") && !f.endsWith("_test.mbt") && !f.endsWith(".generated.mbt"))
  .sort()

const serviceDecls = []
const envDecls = []
const seenIds = new Map()

for (const file of files) {
  const text = readFileSync(join(pkgDir, file), "utf8")
  for (const block of text.split(/^\/\/\/\|$/m)) {
    const lines = block.split("\n")
    const at = lines.findIndex((l) => /^(?:pub(?:\(all\))? |priv )?(?:struct|enum|suberror|type) \w+/.test(l))
    if (at < 0) continue
    const docLines = lines.slice(0, at).map((l) => l.trim())
    const serviceLine = docLines.find((l) => /^\/\/\/\s*@service(?:\s|$)/.test(l))
    const envLine = docLines.find((l) => /^\/\/\/\s*@env(?:\s|$)/.test(l))
    if (!serviceLine && !envLine) continue
    if (serviceLine && envLine) {
      fail(file + ": declaration cannot be marked with both /// @service and /// @env: " + lines[at])
    }
    const annotKind = serviceLine ? "service" : "env"

    const declLine = lines[at]
    const head = /^(pub(?:\(all\))? |priv )?(struct|enum|suberror|type) (\w+)(\[[^\]]*\])?(?:\s*(\{|\())?/.exec(declLine)
    if (!head) fail(file + ": cannot read declaration \"" + declLine + "\"")
    const [, visRaw, declKind, name, generics, opener] = head
    if (declKind !== "struct") {
      fail(file + ": " + name + ": /// @" + annotKind + " is only supported on struct declarations, got " + declKind)
    }
    if (generics) {
      fail(file + ": " + name + " is generic (" + name + generics + "); /// @" + annotKind + " needs a concrete struct")
    }
    const isPub = (visRaw ?? "").startsWith("pub")

    let fields = []
    if (opener === "{") {
      const end = lines.findIndex((l, i) => i > at && l === "}")
      if (end < 0) fail(file + ": cannot find closing '}' for struct " + name)
      fields = parseStructFields(lines.slice(at + 1, end), file, name)
    } else if (opener === "(") {
      if (annotKind === "env") {
        fail(file + ": " + name + ": /// @env requires a record struct whose fields are @Effect.Provided[...]")
      }
      // Newtype wrapper struct (e.g. `pub struct PrimaryDb(Db)`) has no named closure fields.
      fields = []
    } else {
      fail(file + ": cannot read struct body for " + name + ": \"" + declLine + "\"")
    }

    if (serviceLine) {
      const attrMatch = /^\/\/\/\s*@service(?:\s+(.*))?$/.exec(serviceLine)
      const attr = (attrMatch?.[1] ?? "").trim()
      const idMatch = /^id\s*=\s*"([^"]*)"$/.exec(attr)
      if (!idMatch || !idMatch[1].trim()) {
        fail(
          file +
            ": " +
            name +
            ": /// @service requires an explicit non-empty id=\"...\" (e.g. /// @service id=\"app/" +
            name +
            "\")",
        )
      }
      const serviceId = idMatch[1]
      if (seenIds.has(serviceId)) {
        fail(file + ": duplicate @service id \"" + serviceId + "\" on " + name + " (already used by " + seenIds.get(serviceId) + ")")
      }
      seenIds.set(serviceId, name)
      serviceDecls.push({ name, serviceId, isPub, file, fields })
    } else {
      if (!/^\/\/\/\s*@env$/.test(envLine)) {
        fail(file + ": " + name + ": unexpected arguments on /// @env line: \"" + envLine + "\"")
      }
      if (fields.length === 0) {
        fail(file + ": " + name + ": /// @env struct must have at least one @Effect.Provided[...] field")
      }
      const envFields = []
      const seenSvcs = new Set()
      for (const f of fields) {
        const pm = /^(?:@Effect\.)?Provided\[([\s\S]+?)(?:,\s*)?\]$/.exec(f.type)
        if (!pm) {
          fail(file + ": " + name + "." + f.name + ": /// @env requires every field to have type @Effect.Provided[S], got " + f.type)
        }
        const svcType = pm[1].trim()
        if (seenSvcs.has(svcType)) {
          fail(file + ": " + name + ": duplicate @Effect.Provided[" + svcType + "] field")
        }
        seenSvcs.add(svcType)
        envFields.push({ fieldName: f.name, svcType })
      }
      envDecls.push({ name, isPub, file, envFields })
    }
  }
}

if (serviceDecls.length === 0 && envDecls.length === 0) {
  fail("no \"/// @service\" or \"/// @env\" struct in " + pkgDir)
}

const serviceByName = new Map(serviceDecls.map((d) => [d.name, d]))

function resolveEnvCapability(svcType, envDecl) {
  const cross = /^@([A-Za-z0-9_]+)\.([A-Za-z0-9_]+)$/.exec(svcType)
  if (cross) {
    const [, pkgAlias, svcName] = cross
    const dir = resolvePackageDir(pkgAlias)
    const found = findCapabilityInDir(dir, svcName)
    if (found) {
      return {
        traitName: "@" + pkgAlias + "." + found.trait,
        methodName: found.method,
        isPubTrait: found.isPubTrait,
      }
    }
    return {
      traitName: "@" + pkgAlias + ".Has" + svcName,
      methodName: snake(svcName) + "_cap",
      isPubTrait: true,
    }
  }
  const localSvc = serviceByName.get(svcType)
  if (localSvc) {
    return {
      traitName: "Has" + localSvc.name,
      methodName: snake(localSvc.name) + "_cap",
      isPubTrait: localSvc.isPub,
    }
  }
  const foundLocal = findCapabilityInDir(pkgDir, svcType, "services.generated.mbt")
  if (foundLocal) {
    return {
      traitName: foundLocal.trait,
      methodName: foundLocal.method,
      isPubTrait: foundLocal.isPubTrait,
    }
  }
  return {
    traitName: "Has" + svcType,
    methodName: snake(svcType) + "_cap",
    isPubTrait: envDecl.isPub,
  }
}

// ---- emit MoonBit code ---------------------------------------------------------
const blocks = []

for (const d of serviceDecls) {
  const vis = d.isPub ? "pub " : ""
  const traitVis = d.isPub ? "pub(open) " : ""
  const unusedAttr = d.isPub ? "" : "#warnings(\"-unused_value\")\n"
  const sn = snake(d.name)
  const accessor = safeIdent(sn)
  const cap = sn + "_cap"
  const traitName = "Has" + d.name
  const extDoc = "/// - **Extension**: Derived by scripts/gen-service.mjs."

  blocks.push(
    "/// The key of `" + d.name + "` (`" + d.serviceId + "`), derived from `" + d.file + "`.\n///\n" +
      extDoc + "\n" +
      vis + "impl @Effect.ServiceTag for " + d.name + " with fn service_id() {\n  " + JSON.stringify(d.serviceId) + "\n}",
  )
  if (d.isPub) {
    blocks.push("pub extend " + d.name + " with @Effect.ServiceTag::{service_id}")
  }
  blocks.push(
    "/// Capability proof that `" + d.name + "` is present in the environment.\n///\n" +
      extDoc + "\n" +
      traitVis + "trait " + traitName + " {\n  fn " + cap + "(Self) -> @Effect.Provided[" + d.name + "]\n}",
  )
  blocks.push(
    unusedAttr + vis + "impl " + traitName + " for @Effect.Provided[" + d.name + "] with fn " + cap + "(self) {\n  self\n}",
  )
  blocks.push(
    "/// Read `" + d.name + "` from the Effect environment.\n///\n" +
      extDoc + "\n" +
      unusedAttr + vis + "fn[E, R : " + traitName + "] " + accessor + "() -> @Effect.Effect[" + d.name + ", E, R] {\n  @Effect.service(" + traitName + "::" + cap + ")\n}",
  )
  blocks.push(
    "/// Build a `Layer` providing a constant `" + d.name + "` service value.\n///\n" +
      extDoc + "\n" +
      unusedAttr + vis + "fn[E, RIn] " + d.name + "::layer_succeed(value : " + d.name + ") -> @Effect.Layer[@Effect.Provided[" + d.name + "], E, RIn] {\n  @Effect.Layer::succeed(value)\n}",
  )
  blocks.push(
    "/// Build a `Layer` constructing `" + d.name + "` from an effect.\n///\n" +
      extDoc + "\n" +
      unusedAttr + vis + "fn[E, RIn] " + d.name + "::layer(make : @Effect.Effect[" + d.name + ", E, RIn]) -> @Effect.Layer[@Effect.Provided[" + d.name + "], E, RIn] {\n  @Effect.Layer::effect(make)\n}",
  )

  for (const f of d.fields) {
    if (d.isPub && f.isPriv) continue
    const classified = classifyServiceField(f.type)
    if (classified.kind === "data") continue
    if (classified.kind === "skip") {
      console.error("gen-service: note: " + d.file + ": skipping forwarder for " + d.name + "." + f.name + " — " + classified.reason)
      continue
    }
    const paramDecls = classified.params.map((pt, i) => "arg" + i + " : " + pt).join(", ")
    const callArgs = classified.params.map((_, i) => "arg" + i).join(", ")
    blocks.push(
      "/// Forward `" + f.name + "` through `" + d.name + "` from the environment.\n///\n" +
        extDoc + "\n" +
        unusedAttr + vis + "fn[R : " + traitName + "] " + d.name + "::" + f.name + "_(" + paramDecls + ") -> @Effect.Effect[" + classified.retA + ", " + classified.retE + ", R] {\n  " + accessor + "().flat_map(fn(s) { (s." + f.name + ")(" + callArgs + ").relax() })\n}",
    )
  }
}

for (const d of envDecls) {
  for (const f of d.envFields) {
    const capInfo = resolveEnvCapability(f.svcType, d)
    const emitPub = d.isPub && capInfo.isPubTrait
    const vis = emitPub ? "pub " : ""
    blocks.push(
      vis + "impl " + capInfo.traitName + " for " + d.name + " with fn " + capInfo.methodName + "(self) {\n  self." + f.fieldName + "\n}",
    )
    if (emitPub) {
      blocks.push("pub extend " + d.name + " with " + capInfo.traitName + "::{" + capInfo.methodName + "}")
    }
  }
}

function formatted(text) {
  const dir = mkdtempSync(join(tmpdir(), "gen-service-"))
  try {
    const file = join(dir, "out.mbt")
    writeFileSync(file, text)
    const r = spawnSync("moonfmt", ["-w", file], { encoding: "utf8" })
    if (r.error) {
      fail("failed to run `moonfmt` (" + r.error.message + "); ensure `moonfmt` is on PATH")
    }
    if (r.status !== 0) {
      const detail = [r.stdout, r.stderr].filter(Boolean).join("\n").trim()
      fail("moonfmt failed on the generated code (exit " + String(r.status) + ")" + (detail ? ":\n" + detail : ""))
    }
    return readFileSync(file, "utf8")
  } finally {
    rmSync(dir, { recursive: true, force: true })
  }
}

const text = formatted(
  "// Generated by scripts/gen-service.mjs from the \"/// @service\" and \"/// @env\" structs of this package. Do not edit.\n\n" +
    blocks.map((b) => "///|\n" + b + "\n").join("\n"),
)

const summaryParts = []
if (serviceDecls.length > 0) summaryParts.push(serviceDecls.length + " service(s): " + serviceDecls.map((d) => d.name).join(", "))
if (envDecls.length > 0) summaryParts.push(envDecls.length + " env(s): " + envDecls.map((d) => d.name).join(", "))

if (check) {
  const current = existsSync(outFile) ? readFileSync(outFile, "utf8") : ""
  if (current !== text) fail(outFile + " is out of date (run without --check)")
  console.log("gen-service: " + outFile + " is up to date")
} else {
  const current = existsSync(outFile) ? readFileSync(outFile, "utf8") : undefined
  if (current !== text) {
    writeFileSync(outFile, text)
    console.log("gen-service: " + outFile + " (" + summaryParts.join("; ") + ")")
  } else {
    console.log("gen-service: " + outFile + " unchanged (" + summaryParts.join("; ") + ")")
  }
}
