// Node stand-ins for workerd's `cloudflare:*` builtin modules, so audit scripts can import
// `@yielded/agent-platform-cloudflare` modules (and read their service keys / Reference
// defaults) outside workerd. Load with `node --import ./scripts/workerd-stub.mjs …`.
// Only the names those modules import exist; nothing here behaves like workerd.
import { register } from "node:module"

const STUBS = {
  "cloudflare:workers": `
    export class DurableObject { constructor(ctx, env) { this.ctx = ctx; this.env = env } }
    export class WorkerEntrypoint { constructor(ctx, env) { this.ctx = ctx; this.env = env } }
    export class WorkflowEntrypoint { constructor(ctx, env) { this.ctx = ctx; this.env = env } }
    export class RpcTarget {}
    export class RpcStub { constructor(value) { return value } }
    export const env = {}
    export const tracing = { enterSpan: (_name, fn, ...args) => fn(undefined, ...args) }
  `,
  "cloudflare:workflows": `export class NonRetryableError extends Error {}`,
}

const hooks = `
const STUBS = ${JSON.stringify(STUBS)}
export async function resolve(specifier, context, next) {
  if (Object.hasOwn(STUBS, specifier)) {
    return { url: "data:text/javascript," + encodeURIComponent(STUBS[specifier]), shortCircuit: true }
  }
  return next(specifier, context)
}
`
register("data:text/javascript," + encodeURIComponent(hooks), import.meta.url)
