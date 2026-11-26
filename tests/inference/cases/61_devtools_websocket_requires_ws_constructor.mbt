// expect: error 4018 HasWebSocketConstructor

///|
fn missing_ws_for_devtools() -> @Effect.Layer[
  @Effect.NoEnv,
  E1,
  @Effect.NoEnv,
] {
  @DevTools.devtools_websocket_layer(url="ws://127.0.0.1:34437")
}
