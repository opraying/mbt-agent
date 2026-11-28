# opraying/agent

Yielded Agent for MoonBit. MoonBit compiles **to JavaScript**. An agent service is the `@yielded/agent` object itself, typed with `Effect` from [`opraying/effect`](https://github.com/opraying/mbt-effect). There is no second agent runtime in this repository.

Upstream: [`yielded-dev/agent`](https://github.com/yielded-dev/agent) `@0.1.0-beta.192` (`@yielded/agent` and the storage, platform, review, and testing packages). `@yielded/ui` is not bound. `puppeteer-core` is a runtime of the Cloudflare browser host, not a MoonBit package.

```bash
./scripts/agent-build.sh setup
./scripts/agent-build.sh generate
./scripts/agent-build.sh check
./scripts/agent-build.sh test
```

`moon.mod` depends on `opraying/effect@0.3.12`; async comes from the standard library (`moonbitlang/core/async`, marked experimental, so importing packages list it under `allow-experimental-packages`). The npm side pins `effect@4.1.5` (the same runtime `opraying/effect` calls) and `puppeteer-core@24.29.0` so the Cloudflare browser modules resolve. Alchemy deploys stay on `opraying/alchemy`.

| Package | npm |
| --- | --- |
| `Agent` | `@yielded/agent` |
| `AgentStorageSql` | `@yielded/agent-storage-sql` |
| `AgentStorageMemory` | `@yielded/agent-storage-memory` |
| `AgentStorageSqlite` | `@yielded/agent-storage-sqlite` |
| `AgentStoragePostgres` | `@yielded/agent-storage-postgres` |
| `AgentStorageCloudflare` | `@yielded/agent-storage-cloudflare` |
| `AgentAiDecision` | `@yielded/agent-ai-decision` |
| `AgentPrReview` | `@yielded/agent-pr-review` |
| `AgentTesting` | `@yielded/agent-testing` |
| `AgentPlatformNode` | `@yielded/agent-platform-node` |
| `AgentPlatformCloudflare` | `@yielded/agent-platform-cloudflare` |

## Define and run an agent

`@Agent.Agent[In, Out]` is typed by its `@Schema` input and output. `run` needs a language model with its provider and model names, plus a `ThreadHistory`. Leaving one out is a compile error, not a runtime "Service not found". Failures arrive as suberrors you can match: `AgentOutputError`, `ModelProtocolError`, `@Ai.AiError`, and the rest.

```mbt nocheck
let greeter : @Agent.Agent[String, String] = @Agent.Agent::new(
  "greeter",
  input=@Schema.string(),
  output=@Schema.string(),
  instructions="Greet the user by name.",
)
// Offline: a scripted model, its provider/model names, and in-memory threads in one layer.
let env = @AgentTesting.scripted_layer([Output(Json::string("Hello, Ada!"))])
let result = @Async.wait(greeter.run("Ada").provide_layer(env))
// result.output == "Hello, Ada!", result.turns == 1, result.usage.model_calls == 1
```

To give an agent tools, pair each tool with its handler: `@Agent.AgentTool::new(tool, fn(params) { ... })`, then pass `Agent::new(..., tools=[...])`. The agent then provides its own handlers. A tool cannot be declared without a handler, and `run` / `stream` need nothing beyond the model and the thread history:

```mbt nocheck
let add = @Agent.AgentTool::new(add_tool, fn(i) { @Effect.succeed(i.a + i.b) })
let calculator : @Agent.Agent[String, Int] = @Agent.Agent::new(
  "calculator", input=@Schema.string(), output=@Schema.int(), instructions="Use the add tool.", tools=[add],
)
```

`@Agent.ToolAgent::new(..., toolkit~)` is the variant whose handlers come from the environment. Its `run` also requires `@Ai.HasToolHandlers`: `@Ai.Toolkit::to_layer` with MoonBit handlers, or a generated toolkit layer such as `@Agent.context_tools_layer()`. Offline, `@AgentTesting.scripted_tool_layer(turns, handlers~)` combines the two:

```mbt nocheck
let env = @AgentTesting.scripted_tool_layer(
  [ToolCall(id="c1", name="add", params={ "a": 2, "b": 3 }), Output(Json::number(5.0))],
  handlers=toolkit.to_layer([add_tool.handler(fn(i) { @Effect.succeed(i.a + i.b) })]),
)
let result = @Async.wait(calculator.run("what is 2 + 3?").provide_layer(env)) // output 5, turns 2
```

`stream(input)` returns `@Stream.Stream[@Agent.RunEvent, Error, R]`. Its variants are `TextDelta`, `ToolCallStarted`, `ToolCallSucceeded`, `TurnCompleted`, `RunCompleted`, `RunFailed`, and others; `Other(tag~, event~)` carries the rest. `.definition()` gives the untyped `Definition` that the generated registration and durable-host APIs take. See `examples/greeter`.

Await effects with `opraying/effect/Async`. This module does not declare a second `Async` package: MoonBit names both `@Async`, and `import ... as` is not available.

License: Apache-2.0 for this binding. The upstream packages are MIT.
## Durable submission

To keep work across restarts, register agents on a durable host. You submit typed input and get back a typed settlement. Submissions are idempotent per `(thread_id, idempotency_key)`, and those on one thread run in order. The Node host keeps everything in one SQLite file and recovers unsettled work when it starts again.

```mbt nocheck
let host = @AgentPlatformNode.node_host_layer(
  [greeter.register(model=provider_model_layer)], filename="agents.sqlite",
)
let program = @Effect.gen(g => {
  let receipt = greeter.submit("Ada", thread_id="t-1", idempotency_key="req-1").bind(g)
  let settled = greeter.await_settled(receipt).bind(g)
  match settled.outcome {
    Completed(greeting) => println(greeting)
    Failed(error_tag~, message~) => println("\{error_tag}: \{message}")
    Aborted(message~) => println("aborted: \{message}")
  }
})
@Async.wait(program.provide_layer(host))
```

- **Settling is final.** A failed or aborted run is a `Settled` value, not an error. Errors only come from reaching the settlement (`OperationDenied`, `LedgerError`, …) or from admission (`AgentInputError`, `AdmissionConflict`, …).
- **The model layer.** `register` takes the model layer that each attempt is built from; it can't fail. The agent's own `AgentTool` handlers are merged in. For offline tests, use `@AgentTesting.scripted_model_layer(turns)`.
- **Crypto.** `node_host_layer` provides the host's WebCrypto services itself.
- **Following progress.** `agent.observe(receipt, after?)` streams the thread's committed records (`DurableRecord`: `sequence`, `offset`, `kind`, `run_id`, `payload`). The stream ends with this submission's `SubmissionSettled` record. To resume, pass a record's `offset` as `after`.
- **ToolAgent.** `ToolAgent::register(model~, handlers=toolkit.to_layer([...]))` makes a `ToolAgent` durable too, with the same `submit`, `await_settled` and `observe`.