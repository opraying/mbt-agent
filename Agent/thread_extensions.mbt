/// - **Overlay**: higher-order — thread store, projection maintenance, and wake hub bindings
/// over `@yielded/agent/thread`, `@yielded/agent/thread-projection-maintenance`, and
/// `@yielded/agent/wake-scheduler` for constant `Effect` exports omitted by generated modules.

///|
/// Build an in-memory conversation `Store` scoped to the consumer's `Scope`.
///
/// - **Upstream**: `@yielded/agent/thread.makeMemoryStore`
pub fn[E, R : @Effect.HasScope] thread_make_memory_store() -> @Effect.Effect[
  Store,
  E,
  R,
] {
  let _cap : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap)
  @Effect.unsafe_from_js(
    @ffi.ffi_flat_map(@ffi.ffi_promise(ffi_thread_make_memory_store), fn(eff) {
      eff
    }),
  )
}

///|
/// Run at most one due projection backfill batch, returning whether work ran.
///
/// - **Upstream**: `@yielded/agent/thread-projection-maintenance.drainDue`
pub fn[R : HasThreadProjectionMaintenance] thread_projection_maintenance_drain_due() -> @Effect.Effect[
  Bool,
  ThreadProjectionError,
  R,
] {
  let _cap : (R) -> @Effect.Provided[ThreadProjectionMaintenance] = HasThreadProjectionMaintenance::thread_projection_maintenance_cap
  ignore(_cap)
  @Effect.Effect::decode_error_raw(
    @Effect.unsafe_from_js(
      @ffi.ffi_map(
        @ffi.ffi_flat_map(
          @ffi.ffi_promise(ffi_thread_projection_maintenance_drain_due),
          fn(eff) { eff },
        ),
        fn(v) { @ffi.js(@ffi.ffi_to_bool(v)) },
      ),
    ),
    ThreadProjectionError::from_raw,
  )
}

///|
/// Incarnation-local, thread-keyed wake registration hub.
///
/// - **Upstream**: `@yielded/agent/wake-scheduler.WakeSubscriptionHub`
#external
pub type WakeSubscriptionHub

///|
/// Build an incarnation-local, thread-keyed wake subscription hub.
///
/// - **Upstream**: `@yielded/agent/wake-scheduler.makeWakeSubscriptionHub`
pub fn[E, R] wake_scheduler_make_wake_subscription_hub() -> @Effect.Effect[
  WakeSubscriptionHub,
  E,
  R,
] {
  @Effect.unsafe_from_js(
    @ffi.ffi_flat_map(
      @ffi.ffi_promise(ffi_wake_scheduler_make_wake_subscription_hub),
      fn(eff) { eff },
    ),
  )
}

///|
/// Register one `Scope`-owned waiter for `thread_id` and return its one-shot wake effect.
///
/// - **Upstream**: `@yielded/agent/wake-scheduler.WakeSubscriptionHub.subscribe`
pub fn[E, R : @Effect.HasScope] WakeSubscriptionHub::subscribe(
  self : WakeSubscriptionHub,
  thread_id : String,
) -> @Effect.Effect[@Effect.Effect[Unit, @Effect.NoError, @Effect.NoEnv], E, R] {
  let _cap : (R) -> @Effect.Provided[@Effect.Scope] = @Effect.HasScope::scope_cap
  ignore(_cap)
  @Effect.unsafe_from_js(ffi_wake_subscription_hub_subscribe(self, thread_id))
}

///|
/// Wake every currently registered waiter for `thread_id`.
///
/// - **Upstream**: `@yielded/agent/wake-scheduler.WakeSubscriptionHub.notify`
pub fn[E, R] WakeSubscriptionHub::notify(
  self : WakeSubscriptionHub,
  thread_id : String,
) -> @Effect.Effect[Unit, E, R] {
  @Effect.unsafe_from_js(ffi_wake_subscription_hub_notify(self, thread_id))
}
