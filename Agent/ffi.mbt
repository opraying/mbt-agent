///|
extern "js" fn ffi_thread_make_memory_store() -> @ffi.Js =
  #| () => import("@yielded/agent/thread").then((m) => m.makeMemoryStore)

///|
extern "js" fn ffi_thread_projection_maintenance_drain_due() -> @ffi.Js =
  #| () => import("@yielded/agent/thread-projection-maintenance").then((m) => m.drainDue)

///|
extern "js" fn ffi_wake_scheduler_make_wake_subscription_hub() -> @ffi.Js =
  #| () => import("@yielded/agent/wake-scheduler").then((m) => m.makeWakeSubscriptionHub)

///|
extern "js" fn ffi_wake_subscription_hub_subscribe(
  hub : WakeSubscriptionHub,
  thread_id : String,
) -> @ffi.Js =
  #| (hub, threadId) => hub.subscribe(threadId)

///|
extern "js" fn ffi_wake_subscription_hub_notify(
  hub : WakeSubscriptionHub,
  thread_id : String,
) -> @ffi.Js =
  #| (hub, threadId) => hub.notify(threadId)
