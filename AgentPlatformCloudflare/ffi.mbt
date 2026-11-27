///|
extern "js" fn ffi_alarm_publish_committed() -> @ffi.Js =
  #| () => import("@yielded/agent-platform-cloudflare/alarm").then((m) => m.publishCommitted)

///|
extern "js" fn ffi_cloudflare_scheduling_make_schedule_owner_object_class(
  host : @ffi.Js,
  limits : @ffi.Js,
) -> @ffi.Js =
  #| (host, limits) => import("@yielded/agent-platform-cloudflare/cloudflare-scheduling").then((m) => limits === undefined ? m.makeScheduleOwnerObjectClass(host) : m.makeScheduleOwnerObjectClass(host, limits))

///|
extern "js" fn ffi_cloudflare_subscriptions_make_subscription_partition_object_class(
  host : @ffi.Js,
  limits : @ffi.Js,
) -> @ffi.Js =
  #| (host, limits) => import("@yielded/agent-platform-cloudflare/cloudflare-subscriptions").then((m) => limits === undefined ? m.makeSubscriptionPartitionObjectClass(host) : m.makeSubscriptionPartitionObjectClass(host, limits))

///|
extern "js" fn ffi_thread_object_layer_in_host(
  application : @ffi.Js,
  options : @ffi.Js,
) -> @ffi.Js =
  #| (application, options) => import("@yielded/agent-platform-cloudflare/thread-object").then((m) => options === undefined ? m.layerInHost(application) : m.layerInHost(application, options))
