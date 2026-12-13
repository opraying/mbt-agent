# opraying/agent — Consumer Guide

## Architecture

`opraying/agent` provides typed MoonBit bindings (`js` target) over `@yielded/agent` and `opraying/effect`. Agents, tools, thread stores, and platform hosts are backed directly by the upstream JavaScript services and layers, typed in MoonBit with `@Schema.Schema` codecs and `Effect` requirement channels.

## Packages

- Core & Workflows: `Agent` (`Agent`, `ToolAgent`, `AgentTool`, `RunResult`, `in_memory_layer`, `store`), `AgentAiDecision`, `AgentPrReview`
- Platforms: `AgentPlatformNode` (`node_host_layer`, `node_durable_host_layer`), `AgentPlatformCloudflare` (Durable Object host, browser capture)
- Storage Backends: `AgentStorageMemory`, `AgentStorageSql`, `AgentStorageSqlite`, `AgentStoragePostgres`, `AgentStorageCloudflare`
- Testing: `AgentTesting` (`scripted_layer`, `scripted_model_layer`, `scripted_tool_layer`, `ScriptedTurn`)

## Common Usage Patterns

```moonbit
// 1. Agent with an inline MoonBit tool handler + scripted test run
let add = @Agent.AgentTool::new(
  @Ai.Tool::make("add", description="Sum two integers", parameters=params, success=@Schema.int()),
  fn(i) { @Effect.succeed(i.a + i.b) },
)
let calc = @Agent.Agent::new(
  "calculator",
  input=@Schema.string(),
  output=@Schema.int(),
  instructions="Use the add tool.",
  tools=[add],
)
let env = @AgentTesting.scripted_layer([
  @AgentTesting.ScriptedTurn::ToolCall(id="call-1", name="add", params={ "a": 2, "b": 3 }),
  @AgentTesting.ScriptedTurn::Output(Json::number(5.0)),
])
let res = calc.run("What is 2 + 3?").provide_layer(env)

// 2. Direct in-memory thread store usage
let store_prog = @Effect.gen(g => {
  let store = @Agent.store().bind(g)
  let created = store.create("demo-thread").bind(g)
  store.snapshot(created.thread_id()).bind(g)
}).provide_layer(@Agent.in_memory_layer())
```

## Consumer Invariants & Pitfalls

- **`Agent::new` vs `ToolAgent::new`**: Use `Agent::new` when passing `AgentTool` instances with inline handlers; use `ToolAgent::new` when tool handlers are supplied separately via `@Ai.Toolkit::to_layer` in the Effect environment.
- **Test offline with `AgentTesting`**: Use `scripted_layer` with `@AgentTesting.ScriptedTurn` (`Output`, `ToolCall`, etc.) to validate schemas, multi-turn loops, and tool handlers without network calls.
- **Match storage & platform npm peers**: Install only the `@yielded/agent-storage-*` and `@yielded/agent-platform-*` npm packages matching the MoonBit packages you import.
- **JS target only**: All packages target `--target js` and require npm `effect` alongside `@yielded/agent`.
