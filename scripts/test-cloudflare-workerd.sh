#!/usr/bin/env bash
# End-to-end Cloudflare Workers + SQLite Durable Object test against a native `workerd` binary.
# Verifies live submission, settlement, idempotency replay, AdmissionConflict (409), and clean shutdown.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

export PATH="${HOME}/.moon/bin:${PATH}"
ROOT="$(pwd)"

if [[ ! -d "${ROOT}/node_modules/@yielded/agent" || ! -d "${ROOT}/node_modules/effect" || ! -x "${ROOT}/node_modules/.bin/rolldown" ]]; then
  echo "error: npm dependencies missing; run ./scripts/agent-build.sh setup" >&2
  exit 1
fi

WORKERD_BIN="${WORKERD_BIN:-}"
if [[ -z "${WORKERD_BIN}" ]]; then
  for cand in \
    "${ROOT}"/node_modules/@cloudflare/workerd-*/bin/workerd \
    "${ROOT}"/../mbt-alchemy/node_modules/@cloudflare/workerd-*/bin/workerd \
    "${ROOT}"/../../github/mbt-alchemy/node_modules/@cloudflare/workerd-*/bin/workerd; do
    if [[ -x "${cand}" && -f "${cand}" ]]; then
      WORKERD_BIN="${cand}"
      break
    fi
  done
fi

if [[ -z "${WORKERD_BIN}" || ! -x "${WORKERD_BIN}" ]]; then
  if [[ "${AGENT_ALLOW_NO_WORKERD:-0}" == "1" ]]; then
    echo "test-cloudflare-workerd: SKIPPED (AGENT_ALLOW_NO_WORKERD=1; no native @cloudflare/workerd binary found)"
    exit 0
  fi
  echo "FAIL: native @cloudflare/workerd binary not found (set WORKERD_BIN or AGENT_ALLOW_NO_WORKERD=1)" >&2
  exit 1
fi

VERSION="$(sed -n 's/^version *= *"\([^"]*\)".*/\1/p' moon.mod | head -1)"
EFFECT_SPEC="$(sed -n 's/.*"\(opraying\/effect@[^"]*\)".*/\1/p' moon.mod | head -1)"

WORK="$(mktemp -d "${TMPDIR:-/tmp}/agent-workerd-e2e.XXXXXX")"
WORKERD_PID=""
cleanup() {
  if [[ -n "${WORKERD_PID}" ]] && kill -0 "${WORKERD_PID}" 2>/dev/null; then
    kill "${WORKERD_PID}" 2>/dev/null || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      kill -0 "${WORKERD_PID}" 2>/dev/null || break
      sleep 0.2
    done
    if kill -0 "${WORKERD_PID}" 2>/dev/null; then
      kill -9 "${WORKERD_PID}" 2>/dev/null || true
    fi
    wait "${WORKERD_PID}" 2>/dev/null || true
  fi
  rm -rf "${WORK}"
}
trap cleanup EXIT

mkdir -p _release
TARBALL="${ROOT}/_release/agent-${VERSION}.tar.gz"
if [[ "${AGENT_SDK_REUSE:-0}" != 1 || ! -f "${TARBALL}" ]]; then
  ./scripts/pack-sdk.sh >/dev/null
fi

SDK="agent-${VERSION}"
tar -xzf "${TARBALL}" -C "${WORK}"
APP="${WORK}/worker-app"
mkdir -p "${APP}"
ln -s "${ROOT}/node_modules" "${WORK}/node_modules"
ln -s "${ROOT}/node_modules" "${APP}/node_modules"
printf '%s\n' '{ "type": "module" }' > "${WORK}/package.json"
printf '%s\n' '{ "type": "module" }' > "${APP}/package.json"

cat > "${WORK}/moon.work" <<EOF
members = [
  "${SDK}",
  "worker-app",
]
EOF

cat > "${APP}/moon.mod" <<EOF
name = "demo/workerd_e2e"
version = "0.1.0"
import {
  "opraying/agent@${VERSION}",
  "${EFFECT_SPEC}",
}
preferred_target = "js"
supported_targets = "js"
EOF

cat > "${APP}/moon.pkg" <<'EOF'
import {
  "opraying/agent/Agent",
  "opraying/agent/AgentPlatformCloudflare",
  "opraying/agent/AgentTesting",
  "opraying/effect/Effect",
  "opraying/effect/Schema",
}

pkgtype(kind: "executable")

supported_targets = "js"
EOF

cat > "${APP}/main.mbt" <<'EOF'
///|
extern "js" fn install_worker_ready(ready_p : @Effect.EffectRunPromiseOut) -> Unit =
  #| (p) => { globalThis.__mbt_worker_ready = p; }

///|
extern "js" fn install_ask_handler(
  f : (String, String, String, @AgentPlatformCloudflare.CloudflareWorkerEnv) -> @Effect.EffectRunPromiseOut,
) -> Unit =
  #| (f) => { globalThis.__mbt_ask = f; }

///|
fn main {
  let agent = @Agent.Agent::new(
    "cf-workerd-smoke",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Answer concisely on Cloudflare DO.",
  )
  let reg = agent.register(
    model=@AgentTesting.scripted_model_layer([
      Output(Json::string("DO settled: ok")),
    ]),
    version="2",
  )
  let cls_eff : @Effect.Effect[Unit, Error, @Effect.NoEnv] = @AgentPlatformCloudflare.cloudflare_thread_object_class(
    [reg],
    namespace_binding="THREAD_OBJECT",
    deployment_id="workerd-ci-smoke",
    producer_prefix="cf-smoke",
  ).map(fn(cls) {
    @AgentPlatformCloudflare.install_global_thread_object_class(
      cls,
      global_key="__mbt_thread_object_class",
    )
  })
  install_worker_ready(@Effect.run_promise(cls_eff))

  install_ask_handler(fn(thread_id, idem_key, prompt, raw_env) {
    let env = @AgentPlatformCloudflare.CloudflareWorkerEnv::unsafe_from_any(raw_env)
    let cf_layer : @Effect.Layer[
      @Effect.Provided[@AgentPlatformCloudflare.CloudflareThreadClient],
      Error,
      @Effect.NoEnv,
    ] = @AgentPlatformCloudflare.cloudflare_client_layer(
      env,
      namespace_binding="THREAD_OBJECT",
    ).map_error(fn(e) { (e : Error) })
    let flow : @Effect.Effect[
      String,
      Error,
      @Effect.Provided[@AgentPlatformCloudflare.CloudflareThreadClient],
    ] = @Effect.gen(g => {
      let receipt = @AgentPlatformCloudflare.cloudflare_submit(
        agent,
        prompt,
        thread_id~,
        idempotency_key=idem_key,
        registration=reg,
      ).bind(g)
      let settled = @AgentPlatformCloudflare.cloudflare_await_settled(
        agent,
        receipt,
      ).bind(g)
      match settled.outcome {
        Completed(out) =>
          Json::object({
            "status": Json::number(200.0),
            "outcome": Json::string("completed"),
            "submissionId": Json::string(settled.submission_id),
            "output": Json::string(out),
          }).stringify()
        Failed(error_tag~, message~) =>
          Json::object({
            "status": Json::number(500.0),
            "error": Json::string(error_tag),
            "message": Json::string(message),
          }).stringify()
        Aborted(message~) =>
          Json::object({
            "status": Json::number(499.0),
            "error": Json::string("aborted"),
            "message": Json::string(message),
          }).stringify()
      }
    })
    let handled : @Effect.Effect[String, @Effect.NoError, @Effect.NoEnv] = flow
      .provide_layer(cf_layer)
      .catch_(fn(err) {
        let obj = match err {
          @Agent.AdmissionConflict(message~, ..) =>
            Json::object({
              "status": Json::number(409.0),
              "error": Json::string("conflict"),
              "message": Json::string(message),
            })
          other =>
            Json::object({
              "status": Json::number(500.0),
              "error": Json::string("runtime"),
              "message": Json::string(other.to_string()),
            })
        }
        @Effect.succeed(obj.stringify())
      })
    @Effect.run_promise(handled)
  })
}
EOF

(
  cd "${APP}"
  moon check --target js --deny-warn
  moon build --target js --release
)
WORKER_JS="$(find "${WORK}" -path '*/_build/js/release/build/*/workerd_e2e.js' -o -path '*/_build/js/release/build/*/*.js' | grep -v '\.mooncakes' | grep 'workerd_e2e\.js' | head -1)"
[[ -f "${WORKER_JS}" ]] || { echo "ERROR: compiled workerd_e2e.js not found under ${WORK}" >&2; exit 1; }

cat > "${WORK}/worker-entry.mjs" <<EOF
import "${WORKER_JS}";
await globalThis.__mbt_worker_ready;
export const AgentThreadObject = globalThis.__mbt_thread_object_class;
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === "/health") return new Response("ok");
    if (url.pathname === "/ask" && request.method === "POST") {
      const p = await request.json();
      const raw = await globalThis.__mbt_ask(
        String(p.threadId ?? "t-1"),
        String(p.idempotencyKey ?? "k-1"),
        String(p.prompt ?? "hi"),
        env,
      );
      const parsed = JSON.parse(raw);
      return new Response(raw, {
        status: parsed.status || 200,
        headers: { "content-type": "application/json; charset=utf-8" },
      });
    }
    return new Response("not found", { status: 404 });
  },
};
EOF

node --input-type=module - "${WORK}/worker-entry.mjs" "${WORK}/worker.bundle.mjs" "${ROOT}/node_modules/rolldown" <<'EOF'
import path from "node:path";
const [entry, outfile, rolldownDir] = process.argv.slice(2);
const { rolldown } = await import(path.join(rolldownDir, "dist/index.mjs"));
const bundle = await rolldown({
  input: entry,
  platform: "neutral",
  resolve: {
    conditionNames: ["workerd", "worker", "browser", "module", "import", "default"],
    mainFields: ["browser", "module", "main"],
  },
  external: [/^cloudflare:/, /^node:/],
});
await bundle.write({ file: outfile, format: "esm", inlineDynamicImports: true, minify: true });
await bundle.close();
EOF

PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
DO_DIR="${WORK}/do-sqlite"
mkdir -p "${DO_DIR}"

cat > "${WORK}/workerd.capnp" <<EOF
using Workerd = import "/workerd/workerd.capnp";

const config :Workerd.Config = (
  services = [
    (name = "main", worker = .smokeWorker),
    (name = "doStorage", disk = (path = "${DO_DIR}", writable = true)),
  ],
  sockets = [
    (
      name = "http",
      address = "127.0.0.1:${PORT}",
      http = (),
      service = "main",
    ),
  ],
);

const smokeWorker :Workerd.Worker = (
  modules = [
    (name = "worker.bundle.mjs", esModule = embed "worker.bundle.mjs"),
  ],
  compatibilityDate = "2026-01-01",
  compatibilityFlags = ["nodejs_compat"],
  durableObjectNamespaces = [
    (
      className = "AgentThreadObject",
      uniqueKey = "mbt-agent-workerd-ci-smoke-v1",
      enableSql = true,
    ),
  ],
  durableObjectStorage = (localDisk = "doStorage"),
  bindings = [
    (name = "THREAD_OBJECT", durableObjectNamespace = "AgentThreadObject"),
  ],
);
EOF

WORKERD_LOG="${WORK}/workerd.log"
"${WORKERD_BIN}" serve --experimental "${WORK}/workerd.capnp" >"${WORKERD_LOG}" 2>&1 &
WORKERD_PID=$!

for _ in $(seq 1 40); do
  if curl -fsS "http://127.0.0.1:${PORT}/health" >/dev/null 2>&1; then
    break
  fi
  sleep 0.25
done

curl -fsS "http://127.0.0.1:${PORT}/health" >/dev/null || {
  echo "ERROR: workerd did not become healthy" >&2
  cat "${WORKERD_LOG}" >&2 || true
  exit 1
}

python3 - "http://127.0.0.1:${PORT}" <<'PY'
import json, sys, urllib.error, urllib.request

base = sys.argv[1]
def post(body):
    req = urllib.request.Request(
        base + "/ask",
        data=json.dumps(body).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            return resp.status, json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read().decode("utf-8"))

st1, b1 = post({"threadId": "smoke-t1", "idempotencyKey": "k-1", "prompt": "hello"})
assert st1 == 200 and b1["outcome"] == "completed" and b1["output"] == "DO settled: ok", (st1, b1)

st2, b2 = post({"threadId": "smoke-t1", "idempotencyKey": "k-1", "prompt": "hello"})
assert st2 == 200 and b2["submissionId"] == b1["submissionId"], (st2, b2, b1)

st3, b3 = post({"threadId": "smoke-t1", "idempotencyKey": "k-1", "prompt": "conflicting"})
assert st3 == 409 and b3["error"] == "conflict", (st3, b3)

print(f"test-cloudflare-workerd: ok (settled={b1['submissionId']}, replay=idempotent, conflict=409)")
PY
