///|
extern "js" fn test_inert_thread_projection_layer() -> @ffi.Js =
  #| () => import("@yielded/agent/thread-projection-maintenance").then((m) => m.ThreadProjectionMaintenance.layer)

///|
extern "js" fn test_due_thread_projection_service(
  should_fail : Bool,
) -> @ffi.Js =
  #| (shouldFail) => Promise.all([
  #|   import("effect/Effect"),
  #|   import("effect/Option"),
  #|   import("@yielded/agent/thread-projection-maintenance"),
  #| ]).then(([Effect, Option, TPM]) => ({
  #|   applyCommitted: () => Effect.void,
  #|   drain: shouldFail
  #|     ? Effect.fail(TPM.ThreadProjectionError.make({ operation: "drain", message: "projection failed" }))
  #|     : Effect.void,
  #|   pendingDeadline: Effect.succeed(Option.some(0)),
  #| }))

///|
async test "thread_make_memory_store creates a scoped Store that tracks threads" {
  let program : @Effect.Effect[(String, Double), Error, @Effect.NoEnv] = @Effect.scoped(
    @Effect.gen(g => {
      let store = @Agent.thread_make_memory_store().bind(g)
      let _ = store.create("mem-1").bind(g)
      let snap = store.snapshot("mem-1").bind(g)
      (snap.thread_id(), snap.next_sequence())
    }),
  )
  let (id, seq) = @Async.wait(program)
  assert_eq(id, "mem-1")
  assert_eq(seq, 0.0)
}

///|
async test "thread_projection_maintenance_drain_due handles idle, due, and failing projections" {
  let inert_layer : @Effect.Layer[
    @Effect.Provided[@Agent.ThreadProjectionMaintenance],
    @Agent.ThreadProjectionError,
    @Effect.NoEnv,
  ] = @Effect.Layer::unsafe_from_promise(test_inert_thread_projection_layer)
  let idle = @Async.wait(
    @Agent.thread_projection_maintenance_drain_due().provide_layer(inert_layer),
  )
  assert_false(idle)
  let due_layer : @Effect.Layer[
    @Effect.Provided[@Agent.ThreadProjectionMaintenance],
    @Agent.ThreadProjectionError,
    @Effect.NoEnv,
  ] = @Effect.Layer::effect(
    @Effect.unsafe_from_js(
      @ffi.ffi_promise(fn() { test_due_thread_projection_service(false) }),
    ),
  )
  let ran = @Async.wait(
    @Agent.thread_projection_maintenance_drain_due().provide_layer(due_layer),
  )
  assert_true(ran)
  let failing_layer : @Effect.Layer[
    @Effect.Provided[@Agent.ThreadProjectionMaintenance],
    @Agent.ThreadProjectionError,
    @Effect.NoEnv,
  ] = @Effect.Layer::effect(
    @Effect.unsafe_from_js(
      @ffi.ffi_promise(fn() { test_due_thread_projection_service(true) }),
    ),
  )
  let outcome = try {
    let _ = @Async.wait(
      @Agent.thread_projection_maintenance_drain_due().provide_layer(
        failing_layer,
      ),
    )
    "ok"
  } catch {
    @Agent.ThreadProjectionError(operation~, message~, ..) =>
      "err:\{operation}:\{message}"
    e => "other:\{e}"
  }
  assert_eq(outcome, "err:drain:projection failed")
}

///|
async test "wake_scheduler_make_wake_subscription_hub subscribes and notifies waiters" {
  let program : @Effect.Effect[Unit, Error, @Effect.NoEnv] = @Effect.scoped(
    @Effect.gen(g => {
      let hub = @Agent.wake_scheduler_make_wake_subscription_hub().bind(g)
      hub.notify("unwatched").bind(g)
      let waiter = hub.subscribe("thread-w").bind(g)
      hub.notify("thread-w").bind(g)
      g.bind_ok(waiter.relax())
    }),
  )
  @Async.wait(program)
}
