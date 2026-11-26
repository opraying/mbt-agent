// Runtime tests: these run the upstream @yielded/agent services, not just type-check them.

///|
/// A service accessor resolves through the tag's runtime key, so this fails with
/// "Service not found" if a generated `service_id` drifts from the upstream key.
async test "Store from thread_layer_memory creates and snapshots a thread" {
  let layer : @Effect.Layer[
    @Effect.Provided[@Agent.Store],
    Error,
    @Effect.NoEnv,
  ] = @Agent.thread_layer_memory()
  let program : @Effect.Effect[
    (String, Double),
    Error,
    @Effect.Provided[@Agent.Store],
  ] = @Effect.gen(g => {
    let store = @Agent.store().bind(g)
    let _ = store.create("thread-1").bind(g)
    let snap = store.snapshot("thread-1").bind(g)
    (snap.thread_id(), snap.next_sequence())
  })
  let (id, seq) = @Async.wait(program.provide_layer(layer))
  assert_eq(id, "thread-1")
  assert_eq(seq, 0.0)
}

///|
/// Upstream `ThreadNotFound` arrives as the generated `suberror`, with its fields decoded.
async test "Store::snapshot of a missing thread fails with ThreadNotFound" {
  let layer : @Effect.Layer[
    @Effect.Provided[@Agent.Store],
    Error,
    @Effect.NoEnv,
  ] = @Agent.thread_layer_memory()
  let program : @Effect.Effect[
    @Agent.Thread,
    Error,
    @Effect.Provided[@Agent.Store],
  ] = @Agent.store().flat_map(fn(store) { store.snapshot("missing") })
  let outcome = try {
    let _ = @Async.wait(program.provide_layer(layer))
    "succeeded"
  } catch {
    @Agent.ThreadNotFound(thread_id~, ..) => "not found: \{thread_id}"
    e => "other: \{e}"
  }
  assert_eq(outcome, "not found: missing")
}

///|
async test "Store::record_history decodes its ThreadError alias members (was UpstreamError)" {
  let layer : @Effect.Layer[
    @Effect.Provided[@Agent.Store],
    Error,
    @Effect.NoEnv,
  ] = @Agent.thread_layer_memory()
  let program : @Effect.Effect[
    @Agent.Thread,
    Error,
    @Effect.Provided[@Agent.Store],
  ] = @Agent.store().flat_map(fn(store) {
    store.record_history("missing", "run-1", @Ai.Prompt::user("hi"))
  })
  let outcome = try {
    let _ = @Async.wait(program.provide_layer(layer))
    "succeeded"
  } catch {
    @Agent.ThreadNotFound(thread_id~, ..) => "not found: \{thread_id}"
    e => "other: \{e}"
  }
  assert_eq(outcome, "not found: missing")
}
