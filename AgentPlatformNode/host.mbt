/// - **Overlay**: builder-values — a Node durable host for typed agents: registrations come from
/// `@Agent.Agent::register`, options are named parameters, and the host's crypto requirements
/// (`Digest`, `SecureRandom`, …) are provided with WebCrypto.

///|
#module("effect/Layer")
extern "js" fn ffi_node_layer_provide_merge(
  layer : @ffi.Js,
  that : @ffi.Js,
) -> @ffi.Js = "provideMerge"

///|
#module("effect/Layer")
extern "js" fn ffi_node_layer_merge_all_4(
  a : @ffi.Js,
  b : @ffi.Js,
  c : @ffi.Js,
  d : @ffi.Js,
) -> @ffi.Js = "mergeAll"

///|
extern "js" fn ffi_node_host_layer_raw(
  entries : @Agent.HostRegistrations,
  build : (@ffi.Js) -> @ffi.Js,
  provide_merge : (@ffi.Js, @ffi.Js) -> @ffi.Js,
  merge_all_4 : (@ffi.Js, @ffi.Js, @ffi.Js, @ffi.Js) -> @ffi.Js,
) -> @ffi.Js =
  #| (entries, build, provideMerge, mergeAll4) => Promise.all([
  #|   entries,
  #|   import("effect/crypto/Digest"),
  #|   import("effect/crypto/Mac"),
  #|   import("effect/crypto/Aead"),
  #|   import("effect/crypto/Signature"),
  #|   import("effect/crypto/SecureRandom"),
  #| ]).then(([list, D, M, A, S, SR]) => provideMerge(
  #|   build(list),
  #|   provideMerge(
  #|     mergeAll4(D.layerWebCrypto, M.layerWebCrypto, A.layerWebCrypto, S.layerWebCrypto),
  #|     SR.layerWebCrypto,
  #|   ),
  #| ))
// provideMerge, not provide: workers run attempts in the application context, which must
// carry the crypto services too.

///|
fn ffi_node_host_layer(
  entries : @Agent.HostRegistrations,
  build : (@ffi.Js) -> @ffi.Js,
) -> @ffi.Js {
  ffi_node_host_layer_raw(
    entries,
    build,
    fn(a, b) { ffi_node_layer_provide_merge(a, b) },
    fn(a, b, c, d) { ffi_node_layer_merge_all_4(a, b, c, d) },
  )
}

///|
extern "js" fn ffi_node_host_options(
  filename : String,
  deployment_id : String,
  producer_id : String,
  worker_concurrency : @ffi.Js,
) -> @ffi.Js =
  #| (filename, deploymentId, producerId, workerConcurrency) => ({
  #|   filename,
  #|   deploymentId,
  #|   producerId,
  #|   ...(workerConcurrency === undefined ? {} : { workerConcurrency }),
  #| })

///|
/// A Node durable host over the SQLite file `filename` that runs `registrations`
/// (`@Agent.Agent::register`). Submit with `@Agent.Agent::submit` and wait with
/// `@Agent.Agent::await_settled`. The host owns the file exclusively while the layer is alive,
/// and recovers unsettled work from it when built again.
///
/// ```mbt nocheck
/// let host = @AgentPlatformNode.node_host_layer(
///   [greeter.register(model~)],
///   filename="agents.sqlite",
/// )
///
/// let program = @Effect.gen(g => {
///   let receipt = greeter
///     .submit("Ada", thread_id="t-1", idempotency_key="k-1")
///     .bind(g)
///   greeter.await_settled(receipt).bind(g)
/// })
/// ```
///
/// - **Extension**: `node_durable_host_layer` with typed registrations, named options and
///   WebCrypto provided.
pub fn[RIn] node_host_layer(
  registrations : ArrayView[@Agent.Registration],
  filename~ : String,
  deployment_id~ : String = "local",
  producer_id~ : String = "node",
  worker_concurrency? : Int32,
) -> @Effect.Layer[NodeDurableHostProvided, Error, RIn] {
  let entries = @Agent.registration_entries(registrations)
  let options : NodeDurableAgentRuntimeOptions = ffi_node_host_options(
    filename,
    deployment_id,
    producer_id,
    match worker_concurrency {
      Some(n) => @ffi.js(n)
      None => @ffi.ffi_undefined()
    },
  ).cast()
  @Effect.Layer::decode_error_to_upstream(
    @Effect.Layer::unsafe_from_promise(fn() {
      ffi_node_host_layer(entries, fn(list) {
        let layer : @Effect.Layer[NodeDurableHostProvided, Error, RIn] = node_durable_host_layer(
          list.cast(),
          options,
        )
        @ffi.js(layer)
      })
    }),
  )
}
