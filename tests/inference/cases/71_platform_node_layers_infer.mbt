// expect: ok
// @PlatformNode.fs_path_layer discharges FileSystem + Path capabilities cleanly.

///|
fn[E] case_node(
  prog : @Effect.Effect[String, E, @PlatformNode.FsPathEnv],
) -> @Effect.Effect[String, E, @Effect.NoEnv] {
  prog.provide_layer(@PlatformNode.fs_path_layer())
}
