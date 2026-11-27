///|
extern "js" fn test_ensure_workerd_stub() -> @ffi.Js =
  #| () => {
  #|   const k = Symbol.for("mbt-agent/workerd-stub");
  #|   if (globalThis[k]) return Promise.resolve();
  #|   return import("node:module").then((m) => {
  #|     if (!globalThis[k] && typeof m.registerHooks === "function") {
  #|       m.registerHooks({
  #|         resolve(specifier, context, nextResolve) {
  #|           if (specifier === "cloudflare:workers") {
  #|             return {
  #|               url: "data:text/javascript," + encodeURIComponent(
  #|                 "export class DurableObject { constructor(ctx, env) { this.ctx = ctx; this.env = env } }\n" +
  #|                 "export class WorkerEntrypoint { constructor(ctx, env) { this.ctx = ctx; this.env = env } }\n" +
  #|                 "export class WorkflowEntrypoint { constructor(ctx, env) { this.ctx = ctx; this.env = env } }\n" +
  #|                 "export class RpcTarget {}\n" +
  #|                 "export class RpcStub { constructor(v) { return v } }\n" +
  #|                 "export const env = {}\n" +
  #|                 "export const tracing = { enterSpan: (_name, fn, ...args) => fn(undefined, ...args) }\n"
  #|               ),
  #|               shortCircuit: true,
  #|             };
  #|           }
  #|           if (specifier === "cloudflare:workflows") {
  #|             return {
  #|               url: "data:text/javascript," + encodeURIComponent("export class NonRetryableError extends Error {}\n"),
  #|               shortCircuit: true,
  #|             };
  #|           }
  #|           return nextResolve(specifier, context);
  #|         },
  #|       });
  #|       globalThis[k] = true;
  #|     }
  #|   });
  #| }

///|
extern "js" fn test_mock_thread_publication(
  on_invalidate : () -> Unit,
  on_drain : () -> Unit,
) -> @ffi.Js =
  #| (onInvalidate, onDrain) => Promise.all([
  #|   import("effect/Effect"),
  #|   import("effect/Option"),
  #| ]).then(([Effect, Option]) => ({
  #|   invalidate: Effect.sync(onInvalidate),
  #|   prepareGeneration: () => Effect.void,
  #|   drain: Effect.sync(() => { onDrain(); return Option.none(); }),
  #| }))

///|
extern "js" fn test_is_function(v : @ffi.Js) -> Bool =
  #| (v) => typeof v === "function"

///|
extern "js" fn test_empty_layer() -> @ffi.Js =
  #| () => import("effect/Layer").then((L) => L.empty)

///|
extern "js" fn test_layer_is_object(layer : @ffi.Js) -> Bool =
  #| (l) => l !== null && typeof l === "object"

///|
#warnings("-struct_never_constructed")
struct ScheduleHostEnv {
  auth : @Effect.Provided[@Agent.ScheduleAuthorizer]
  ns : @Effect.Provided[@AgentPlatformCloudflare.ThreadObjectNamespace]
}

///|
impl @Agent.HasScheduleAuthorizer for ScheduleHostEnv with fn schedule_authorizer_cap(
  self,
) {
  self.auth
}

///|
impl @AgentPlatformCloudflare.HasThreadObjectNamespace for ScheduleHostEnv with fn thread_object_namespace_cap(
  self,
) {
  self.ns
}

///|
#warnings("-struct_never_constructed")
struct SubscriptionHostEnv {
  auth : @Effect.Provided[@Agent.SubscriptionAuthorizer]
  sources : @Effect.Provided[@Agent.EventSources]
  bindings : @Effect.Provided[@Agent.SubscriptionInputBindings]
  ns : @Effect.Provided[@AgentPlatformCloudflare.ThreadObjectNamespace]
}

///|
impl @Agent.HasSubscriptionAuthorizer for SubscriptionHostEnv with fn subscription_authorizer_cap(
  self,
) {
  self.auth
}

///|
impl @Agent.HasEventSources for SubscriptionHostEnv with fn event_sources_cap(
  self,
) {
  self.sources
}

///|
impl @Agent.HasSubscriptionInputBindings for SubscriptionHostEnv with fn subscription_input_bindings_cap(
  self,
) {
  self.bindings
}

///|
impl @AgentPlatformCloudflare.HasThreadObjectNamespace for SubscriptionHostEnv with fn thread_object_namespace_cap(
  self,
) {
  self.ns
}

///|
#warnings("-struct_never_constructed")
struct ThreadHostEnv {
  cfg : @Effect.Provided[
    @AgentPlatformCloudflare.CloudflareDurableRuntimeConfig,
  ]
  digest : @Effect.Provided[@Crypto.Digest]
  do_fp : @Effect.Provided[@AgentStorageCloudflare.DoStorageFailpoint]
  ctx : @Effect.Provided[@AgentPlatformCloudflare.DurableObjectContext]
  fp : @Effect.Provided[@Agent.DurableRuntimeFailpoint]
  rand : @Effect.Provided[@Crypto.SecureRandom]
  sql : @Effect.Provided[@Sql.SqlClient]
  alarm : @Effect.Provided[@AgentPlatformCloudflare.ThreadMaintenanceAlarm]
  mfp : @Effect.Provided[@AgentPlatformCloudflare.ThreadMaintenanceFailpoint]
  ns : @Effect.Provided[@AgentPlatformCloudflare.ThreadObjectNamespace]
  place : @Effect.Provided[@AgentPlatformCloudflare.ThreadObjectPlacement]
}

///|
impl @AgentPlatformCloudflare.HasCloudflareDurableRuntimeConfig for ThreadHostEnv with fn cloudflare_durable_runtime_config_cap(
  self,
) {
  self.cfg
}

///|
impl @Crypto.HasDigest for ThreadHostEnv with fn digest_cap(self) {
  self.digest
}

///|
impl @AgentStorageCloudflare.HasDoStorageFailpoint for ThreadHostEnv with fn do_storage_failpoint_cap(
  self,
) {
  self.do_fp
}

///|
impl @AgentPlatformCloudflare.HasDurableObjectContext for ThreadHostEnv with fn durable_object_context_cap(
  self,
) {
  self.ctx
}

///|
impl @Agent.HasDurableRuntimeFailpoint for ThreadHostEnv with fn durable_runtime_failpoint_cap(
  self,
) {
  self.fp
}

///|
impl @Crypto.HasSecureRandom for ThreadHostEnv with fn secure_random_cap(self) {
  self.rand
}

///|
impl @Sql.HasSqlClient for ThreadHostEnv with fn sql_client_cap(self) {
  self.sql
}

///|
impl @AgentPlatformCloudflare.HasThreadMaintenanceAlarm for ThreadHostEnv with fn thread_maintenance_alarm_cap(
  self,
) {
  self.alarm
}

///|
impl @AgentPlatformCloudflare.HasThreadMaintenanceFailpoint for ThreadHostEnv with fn thread_maintenance_failpoint_cap(
  self,
) {
  self.mfp
}

///|
impl @AgentPlatformCloudflare.HasThreadObjectNamespace for ThreadHostEnv with fn thread_object_namespace_cap(
  self,
) {
  self.ns
}

///|
impl @AgentPlatformCloudflare.HasThreadObjectPlacement for ThreadHostEnv with fn thread_object_placement_cap(
  self,
) {
  self.place
}

///|
async fn await_workerd_stub() -> Unit {
  let eff : @Effect.Effect[Unit, Error, @Effect.NoEnv] = @Effect.unsafe_from_js(
    @ffi.ffi_promise(fn() { test_ensure_workerd_stub() }),
  )
  @Async.wait(eff)
}

///|
async fn[A] await_no_err(
  eff : @Effect.Effect[A, @Effect.NoError, @Effect.NoEnv],
) -> A {
  @Async.wait(eff)
}

///|
async test "alarm_publish_committed invalidates and drains ThreadPublication" {
  await_workerd_stub()
  let calls : Array[String] = []
  let pub_layer : @Effect.Layer[
    @Effect.Provided[@AgentPlatformCloudflare.ThreadPublication],
    Error,
    @Effect.NoEnv,
  ] = @Effect.Layer::effect(
    @Effect.unsafe_from_js(
      @ffi.ffi_promise(fn() {
        test_mock_thread_publication(fn() { calls.push("invalidate") }, fn() {
          calls.push("drain")
        })
      }),
    ),
  )
  @Async.wait(
    @AgentPlatformCloudflare.alarm_publish_committed().provide_layer(pub_layer),
  )
  assert_eq(calls, ["invalidate", "drain"])
}

///|
async test "Cloudflare DurableObject class factories and layerInHost construct valid runtime artifacts" {
  await_workerd_stub()
  let schedule_host : @Effect.Layer[ScheduleHostEnv, Error, @Effect.NoEnv] = @Effect.Layer::unsafe_from_promise(
    test_empty_layer,
  )
  let schedule_cls = await_no_err(
    @AgentPlatformCloudflare.cloudflare_scheduling_make_schedule_owner_object_class(
      schedule_host,
    ),
  )
  assert_true(test_is_function(@ffi.js(schedule_cls)))
  let sub_host : @Effect.Layer[SubscriptionHostEnv, Error, @Effect.NoEnv] = @Effect.Layer::unsafe_from_promise(
    test_empty_layer,
  )
  let sub_cls = await_no_err(
    @AgentPlatformCloudflare.cloudflare_subscriptions_make_subscription_partition_object_class(
      sub_host,
    ),
  )
  assert_true(test_is_function(@ffi.js(sub_cls)))
  let app : @Effect.Layer[
    @Effect.Provided[@Agent.DurableAgentRuntime],
    Error,
    @Effect.NoEnv,
  ] = @Effect.Layer::unsafe_from_promise(test_empty_layer)
  let host_layer : @Effect.Layer[
    @AgentPlatformCloudflare.ThreadObjectProvided,
    Error,
    ThreadHostEnv,
  ] = @AgentPlatformCloudflare.thread_object_layer_in_host(app)
  assert_true(test_layer_is_object(@ffi.js(host_layer)))
}
