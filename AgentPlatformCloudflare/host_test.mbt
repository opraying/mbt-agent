///|
extern "js" fn test_read_global_thread_object(global_key : String) -> @ffi.Js =
  #| (globalKey) => globalThis[globalKey]

///|
extern "js" fn test_clear_global_thread_object(global_key : String) -> Unit =
  #| (globalKey) => { delete globalThis[globalKey]; }

///|
extern "js" fn test_make_empty_obj() -> @ffi.Js =
  #| () => ({})

///|
async test "cloudflare_thread_object_class and install_global_thread_object_class construct a DO class" {
  await_workerd_stub()
  let agent = @Agent.Agent::new(
    "cf-greeter",
    input=@Schema.string(),
    output=@Schema.string(),
    instructions="Greet from Cloudflare Durable Object.",
  )
  let reg = agent.register(
    model=@AgentTesting.scripted_model_layer([
      Output(Json::string("Hello from DO!")),
    ]),
    version="2",
  )
  assert_eq(reg.version(), "2")
  let cls = @Async.wait(
    @AgentPlatformCloudflare.cloudflare_thread_object_class(
      [reg],
      namespace_binding="THREAD_OBJECT",
    ),
  )
  assert_true(test_is_function(@ffi.js(cls)))
  let key = "__test_mbt_thread_object_class"
  @AgentPlatformCloudflare.install_global_thread_object_class(
    cls,
    global_key=key,
  )
  assert_true(test_is_function(test_read_global_thread_object(key)))
  test_clear_global_thread_object(key)
}

///|
async test "cloudflare_client_layer reports CloudflareBindingError on missing DO binding" {
  await_workerd_stub()
  let raw_obj = test_make_empty_obj()
  let env = @AgentPlatformCloudflare.CloudflareWorkerEnv::unsafe_from_any(
    raw_obj,
  )
  let layer : @Effect.Layer[
    @Effect.Provided[@AgentPlatformCloudflare.CloudflareThreadClient],
    @AgentPlatformCloudflare.CloudflareBindingError,
    @Effect.NoEnv,
  ] = @AgentPlatformCloudflare.cloudflare_client_layer(
    env,
    namespace_binding="MISSING_DO",
  )
  let prog : @Effect.Effect[
    @AgentPlatformCloudflare.CloudflareThreadClient,
    @AgentPlatformCloudflare.CloudflareBindingError,
    @Effect.Provided[@AgentPlatformCloudflare.CloudflareThreadClient],
  ] = @AgentPlatformCloudflare.cloudflare_thread_client()
  let res : Result[@AgentPlatformCloudflare.CloudflareThreadClient, Error] = Ok(
    @Async.wait(prog.provide_layer(layer)),
  ) catch {
    e => Err(e)
  }
  guard res is Err(err) else {
    fail("expected CloudflareBindingError when namespace binding is missing")
  }
  assert_true(err is @AgentPlatformCloudflare.CloudflareBindingError(..))
}
