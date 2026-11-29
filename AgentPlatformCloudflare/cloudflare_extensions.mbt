/// - **Overlay**: builder-values — Cloudflare Durable Object class factories, host-composed
/// `ThreadObject.layerInHost`, and alarm publication helpers over `@yielded/agent-platform-cloudflare`.

///|
/// Invalidate and drain `ThreadPublication` once after a committed source mutation.
///
/// - **Upstream**: `@yielded/agent-platform-cloudflare/alarm.publishCommitted`
pub fn[E, R : HasThreadPublication] alarm_publish_committed() -> @Effect.Effect[
  Unit,
  E,
  R,
] {
  let _cap : (R) -> @Effect.Provided[ThreadPublication] = HasThreadPublication::thread_publication_cap
  ignore(_cap)
  @Effect.unsafe_from_js(
    @ffi.ffi_flat_map(@ffi.ffi_promise(ffi_alarm_publish_committed), fn(eff) {
      eff
    }),
  )
}

///|
/// Cloudflare Durable Object class managing durable agent schedules for one owner.
///
/// - **Upstream**: `@yielded/agent-platform-cloudflare/cloudflare-scheduling.ScheduleOwnerObjectClass`
#external
pub type ScheduleOwnerObjectClass

///|
/// Scheduling limits configuration for `cloudflare_scheduling_make_schedule_owner_object_class`.
///
/// - **Extension**: Opaque limits configuration handle for `@yielded/agent-platform-cloudflare/cloudflare-scheduling`.
#external
pub type CloudflareSchedulingLimits

///|
/// Construct a `CloudflareSchedulingLimits` handle from a MoonBit `Json` object.
///
/// - **Extension**: JSON constructor for `CloudflareSchedulingLimits`.
pub fn CloudflareSchedulingLimits::from_json(
  json : Json,
) -> CloudflareSchedulingLimits {
  @ffi.ffi_json_to_js(json).cast()
}

///|
/// Build a Durable Object class for schedule owners from a `host` layer providing `ScheduleAuthorizer` and `ThreadObjectNamespace`.
///
/// - **Upstream**: `@yielded/agent-platform-cloudflare/cloudflare-scheduling.makeScheduleOwnerObjectClass`
pub fn[
  HostOut : @Agent.HasScheduleAuthorizer + HasThreadObjectNamespace,
  HostE,
  HostIn,
  E,
  R,
] cloudflare_scheduling_make_schedule_owner_object_class(
  host : @Effect.Layer[HostOut, HostE, HostIn],
  limits? : CloudflareSchedulingLimits,
) -> @Effect.Effect[ScheduleOwnerObjectClass, E, R] {
  let _cap_auth : (HostOut) -> @Effect.Provided[@Agent.ScheduleAuthorizer] = @Agent.HasScheduleAuthorizer::schedule_authorizer_cap
  let _cap_ns : (HostOut) -> @Effect.Provided[ThreadObjectNamespace] = HasThreadObjectNamespace::thread_object_namespace_cap
  ignore((_cap_auth, _cap_ns))
  @Effect.unsafe_from_js(
    @ffi.ffi_promise(fn() {
      ffi_cloudflare_scheduling_make_schedule_owner_object_class(
        @ffi.js(host),
        match limits {
          Some(l) => @ffi.js(l)
          None => @ffi.ffi_undefined()
        },
      )
    }),
  )
}

///|
/// Cloudflare Durable Object class managing source-addressed subscriptions.
///
/// - **Upstream**: `@yielded/agent-platform-cloudflare/cloudflare-subscriptions.SubscriptionPartitionObjectClass`
#external
pub type SubscriptionPartitionObjectClass

///|
/// Build a source-addressed Durable Object class for subscriptions from a `host` layer.
///
/// - **Upstream**: `@yielded/agent-platform-cloudflare/cloudflare-subscriptions.makeSubscriptionPartitionObjectClass`
pub fn[
  HostOut : @Agent.HasSubscriptionAuthorizer + @Agent.HasEventSources + @Agent.HasSubscriptionInputBindings + HasThreadObjectNamespace,
  HostE,
  HostIn,
  E,
  R,
] cloudflare_subscriptions_make_subscription_partition_object_class(
  host : @Effect.Layer[HostOut, HostE, HostIn],
  limits? : CloudflareSubscriptionsLimits,
) -> @Effect.Effect[SubscriptionPartitionObjectClass, E, R] {
  let _cap_auth : (HostOut) -> @Effect.Provided[@Agent.SubscriptionAuthorizer] = @Agent.HasSubscriptionAuthorizer::subscription_authorizer_cap
  let _cap_src : (HostOut) -> @Effect.Provided[@Agent.EventSources] = @Agent.HasEventSources::event_sources_cap
  let _cap_bind : (HostOut) -> @Effect.Provided[
    @Agent.SubscriptionInputBindings,
  ] = @Agent.HasSubscriptionInputBindings::subscription_input_bindings_cap
  let _cap_ns : (HostOut) -> @Effect.Provided[ThreadObjectNamespace] = HasThreadObjectNamespace::thread_object_namespace_cap
  ignore((_cap_auth, _cap_src, _cap_bind, _cap_ns))
  @Effect.unsafe_from_js(
    @ffi.ffi_promise(fn() {
      ffi_cloudflare_subscriptions_make_subscription_partition_object_class(
        @ffi.js(host),
        match limits {
          Some(l) => @ffi.js(l)
          None => @ffi.ffi_undefined()
        },
      )
    }),
  )
}

///|
fn decode_thread_object_host_error(raw : @Effect.RawError) -> Error? {
  let e : Error = match raw.tag() {
    "DurableAlarmError" => DurableAlarmError::from_raw(raw)
    "MessageDeliveryError" => @Agent.MessageDeliveryError::from_raw(raw)
    "DoStorageCompatibilityError" =>
      @AgentStorageCloudflare.DoStorageCompatibilityError::from_raw(raw)
    "DoStorageCorruptionError" =>
      @AgentStorageCloudflare.DoStorageCorruptionError::from_raw(raw)
    "DoStorageError" => @AgentStorageCloudflare.DoStorageError::from_raw(raw)
    _ => return None
  }
  Some(e)
}

///|
/// Build the `ThreadObject` application runtime over an existing host `SqlClient` and native ports.
///
/// - **Upstream**: `@yielded/agent-platform-cloudflare/thread-object.layerInHost`
pub fn[
  AppOut : @Agent.HasDurableAgentRuntime,
  AppErr,
  AppR,
  RIn : HasCloudflareDurableRuntimeConfig + @Crypto.HasDigest + @AgentStorageCloudflare.HasDoStorageFailpoint + HasDurableObjectContext + @Agent.HasDurableRuntimeFailpoint + @Crypto.HasSecureRandom + @Sql.HasSqlClient + HasThreadMaintenanceAlarm + HasThreadMaintenanceFailpoint + HasThreadObjectNamespace + HasThreadObjectPlacement,
] thread_object_layer_in_host(
  application : @Effect.Layer[AppOut, AppErr, AppR],
  options? : ThreadObjectOptionsHandle,
) -> @Effect.Layer[ThreadObjectProvided, Error, RIn] {
  let _cap_cfg : (RIn) -> @Effect.Provided[CloudflareDurableRuntimeConfig] = HasCloudflareDurableRuntimeConfig::cloudflare_durable_runtime_config_cap
  let _cap_digest : (RIn) -> @Effect.Provided[@Crypto.Digest] = @Crypto.HasDigest::digest_cap
  let _cap_do_fp : (RIn) -> @Effect.Provided[
    @AgentStorageCloudflare.DoStorageFailpoint,
  ] = @AgentStorageCloudflare.HasDoStorageFailpoint::do_storage_failpoint_cap
  let _cap_ctx : (RIn) -> @Effect.Provided[DurableObjectContext] = HasDurableObjectContext::durable_object_context_cap
  let _cap_fp : (RIn) -> @Effect.Provided[@Agent.DurableRuntimeFailpoint] = @Agent.HasDurableRuntimeFailpoint::durable_runtime_failpoint_cap
  let _cap_rand : (RIn) -> @Effect.Provided[@Crypto.SecureRandom] = @Crypto.HasSecureRandom::secure_random_cap
  let _cap_sql : (RIn) -> @Effect.Provided[@Sql.SqlClient] = @Sql.HasSqlClient::sql_client_cap
  let _cap_alarm : (RIn) -> @Effect.Provided[ThreadMaintenanceAlarm] = HasThreadMaintenanceAlarm::thread_maintenance_alarm_cap
  let _cap_mfp : (RIn) -> @Effect.Provided[ThreadMaintenanceFailpoint] = HasThreadMaintenanceFailpoint::thread_maintenance_failpoint_cap
  let _cap_ns : (RIn) -> @Effect.Provided[ThreadObjectNamespace] = HasThreadObjectNamespace::thread_object_namespace_cap
  let _cap_place : (RIn) -> @Effect.Provided[ThreadObjectPlacement] = HasThreadObjectPlacement::thread_object_placement_cap
  let _cap_app : (AppOut) -> @Effect.Provided[@Agent.DurableAgentRuntime] = @Agent.HasDurableAgentRuntime::durable_agent_runtime_cap
  ignore(
    (
      _cap_cfg, _cap_digest, _cap_do_fp, _cap_ctx, _cap_fp, _cap_rand, _cap_sql,
      _cap_alarm, _cap_mfp, _cap_ns, _cap_place, _cap_app,
    ),
  )
  let raw_layer : @Effect.Layer[ThreadObjectProvided, Error, RIn] = @Effect.Layer::unsafe_from_promise(fn() {
      ffi_thread_object_layer_in_host(
        @ffi.js(application),
        match options {
          Some(o) => @ffi.js(o)
          None => @ffi.ffi_undefined()
        },
      )
    },
  )
  @Effect.Layer::decode_error_or_upstream_raw(
    raw_layer, decode_thread_object_host_error,
  )
}
