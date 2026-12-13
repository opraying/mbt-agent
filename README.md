# opraying/agent

Yielded Agent (`@yielded/agent` and sibling storage/platform/testing packages) for MoonBit (`js` target), typed with `Effect`, `Layer`, and `Schema` from `opraying/effect`.

- **Supported targets**: `js`
- **Dependencies**: `opraying/effect` (plus npm `@yielded/agent`, sibling `@yielded/agent-*` packages used by your app, and `effect`)

## Packages

| Group | Packages | Role |
| --- | --- | --- |
| Core & Extensions | `opraying/agent/Agent` | Typed `Agent`, `ToolAgent`, `AgentTool`, `RunResult`, `RunUsage`, durable threads (`store`, `in_memory_layer`, `thread_store`, `schedule_store`, `subscription_store`), budgets, and browser tools |
| | `opraying/agent/AgentAiDecision` | Structured AI decision workflows |
| | `opraying/agent/AgentPrReview` | Pull-request review workflows and helpers |
| Platforms | `opraying/agent/AgentPlatformNode` | Node durable agent host (`node_host_layer`, `node_durable_host_layer`, `node_wake_scheduler_layer`) |
| | `opraying/agent/AgentPlatformCloudflare` | Cloudflare Durable Object / Workers host, alarms, and browser capture integrations |
| Storage Backends | `opraying/agent/AgentStorageMemory`, `AgentStorageSql`, `AgentStorageSqlite`, `AgentStoragePostgres`, `AgentStorageCloudflare` | Thread, schedule, subscription, message delivery, and semantic memory layers for memory, SQL, SQLite, Postgres, and Cloudflare |
| Testing | `opraying/agent/AgentTesting` | Deterministic offline model and tool testing (`scripted_layer`, `scripted_model_layer`, `scripted_tool_layer`, `ScriptedTurn`) |

## Usage

Add `opraying/agent` to your `moon.mod` and install `@yielded/agent` and `effect` (plus `@yielded/agent-testing` for offline tests):

```json
{
  "opraying/agent": "0.7.1"
}
```

Define a typed `Agent` (with optional `AgentTool` handlers) and run it against `@AgentTesting.scripted_layer` or a live model layer:

```moonbit
fn greeter() -> @Agent.Agent[String, String] {
  @Agent.Agent::new(
    "greeter",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Greet the user by name in one short sentence.",
  )
}

async fn main {
  let env = @AgentTesting.scripted_layer([
    @AgentTesting.ScriptedTurn::Output(Json::string("Hello, Ada!")),
  ])
  let result = greeter().run("Ada").provide_layer(env) |> @Async.wait
  println("\{result.output} (turns=\{result.turns})")
}
```

### Runtime Notes

- **Target restriction**: `opraying/agent` compiles only for `--target js`.
- **Scope exclusions**: `@yielded/ui` is not included; `puppeteer-core` remains encapsulated inside the Cloudflare browser host (`AgentPlatformCloudflare`).

## Changelog & License

See [CHANGELOG.md](CHANGELOG.md) for release history and [LICENSE](LICENSE) (Apache-2.0). Copyright the opraying contributors. Upstream `@yielded/agent` packages are MIT.
