// expect: error 4018 NoEnv does not implement trait @opraying/effect/FileSystem.HasFileSystem
// Cross-service Layer dependencies (`KeyValueStore::file_system_layer` requiring `HasFileSystem + HasPath`) are checked on `RIn`.

///|
fn case() -> @Effect.Layer[
  @Effect.Provided[@Persistence.KeyValueStore],
  @FileSystem.PlatformError,
  @Effect.NoEnv,
] {
  @Persistence.KeyValueStore::file_system_layer("/kv")
}
