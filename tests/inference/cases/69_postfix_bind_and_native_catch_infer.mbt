// expect: ok
// Postfix .bind/.bind_other/.bind_ok/.bind_map and native catch { ... } with catch_all_succeed.

///|
fn[R : @FileSystem.HasFileSystem] case_postfix(
  path : String,
) -> @Effect.Effect[String, E1, R] {
  @Effect.gen(g => {
    let fs = @FileSystem.file_system().bind_ok(g)
    let exists = fs.exists(path).bind_map(g, _ => A1)
    let recovered = f2(1).bind_other(g) catch { A2 => "ok" }
    let base = f1(1).catch_all_succeed(_ => 0).bind_ok(g)
    if exists && base >= 0 {
      recovered
    } else {
      "empty"
    }
  })
}
