// expect: error 4018 NoEnv does not implement trait @opraying/effect/Effect.HasScope
// Generated bindings keep the R of the TypeScript signature: `makeTempFileScoped` returns `Effect<string, PlatformError, Scope>`, so running it without `scoped` is a compile error.

///|
fn case(fs : @FileSystem.FileSystem) -> String raise {
  let temp : @Effect.Effect[String, @FileSystem.PlatformError, @Effect.NoEnv] = fs.make_temp_file_scoped()
  temp.run_sync()
}
