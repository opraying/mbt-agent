#!/usr/bin/env bash
# Scaffold a minimal idiomatic MoonBit + Effect app under examples/<name>/.
# Usage: ./scripts/new-app.sh <name>
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if [[ $# -ne 1 ]]; then
  echo "Usage: ./scripts/new-app.sh <name>" >&2
  exit 1
fi

NAME="$1"
if [[ ! "${NAME}" =~ ^[a-zA-Z0-9_-]+$ ]]; then
  echo "error: app name must match ^[a-zA-Z0-9_-]+$ (got '${NAME}')" >&2
  exit 1
fi

DIR="examples/${NAME}"
if [[ -e "${DIR}" ]]; then
  echo "error: ${DIR} already exists" >&2
  exit 1
fi

mkdir -p "${DIR}"

cat > "${DIR}/moon.pkg" <<'EOF'
import {
  "opraying/agent/Agent",
  "opraying/effect/Effect",
  "opraying/effect/Schema",
}

pkgtype(kind: "executable")

supported_targets = "js"
EOF

cat > "${DIR}/main.mbt" <<'EOF'
///|
fn main {
  let schema = @Schema.from_json_string(@Schema.tuple2(@Schema.string(), @Schema.int()))
  let decoded = schema.decode("[\"agent\",1]")
  let _layer = @Agent.layer
  println(@Effect.succeed(decoded).to_string())
  ignore(_layer)
}
EOF

echo "Created ${DIR}/ (run with: ./scripts/agent-build.sh run ${DIR})"
