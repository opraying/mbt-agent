///|
/// The in-memory thread store, used directly: create a thread, read it back,
/// and match the snapshot. No model is involved.
fn main {
  let layer = @Agent.in_memory_layer()
  let program : @Effect.Effect[(String, Double), Error, @Effect.NoEnv] = @Effect.gen(g => {
      let store = @Agent.store().bind(g)
      let created = store.create("demo-thread").bind(g)
      let snap = store.snapshot(created.thread_id()).bind(g)
      match snap.thread_id() {
        "demo-thread" => (snap.thread_id(), snap.next_sequence())
        other => abort("unexpected thread \{other}")
      }
    },
  ).provide_layer(layer)
  let done : @Effect.Effect[Unit, @Effect.NoError, @Effect.NoEnv] = program
    .exit()
    .map(fn(exit) {
      match exit {
        Success((id, seq)) => println("agent: thread=\{id} seq=\{seq}")
        Failure(Fail(e)) => abort("agent app failed: \{e}")
        Failure(_) => abort("agent app died")
      }
    })
  ignore(done.run_fork())
}
