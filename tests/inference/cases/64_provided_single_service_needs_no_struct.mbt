// expect: ok

///|
fn[R : @FileSystem.HasFileSystem] read_cfg() -> @Effect.Effect[
  String,
  @FileSystem.PlatformError,
  R,
] {
  @FileSystem.file_system().flat_map(fs => fs.read_file_string("/etc/app.conf"))
}

///|
fn via_layer() -> @Effect.Effect[
  String,
  @FileSystem.PlatformError,
  @Effect.NoEnv,
] {
  read_cfg().provide_layer(@FileSystem.layer(@FileSystem.memory()))
}

///|
fn via_value() -> @Effect.Effect[
  String,
  @FileSystem.PlatformError,
  @Effect.NoEnv,
] {
  read_cfg().provide_one(@FileSystem.memory())
}
