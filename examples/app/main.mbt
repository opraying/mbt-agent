///|
/// The in-memory thread store, used directly: create a thread, read it back,
/// and match the snapshot. No model is involved.
async fn main {
  let layer = @Agent.in_memory_layer()
  let (id, seq) = @Effect.gen(g => {
      let store = @Agent.store().bind(g)
      let created = store.create("demo-thread").bind(g)
      let snap = store.snapshot(created.thread_id()).bind(g)
      match snap.thread_id() {
        "demo-thread" => (snap.thread_id(), snap.next_sequence())
        other => abort("unexpected thread \{other}")
      }
    }).provide_layer(layer)
    |> @Async.wait
  println("agent: thread=\{id} seq=\{seq}")
}
