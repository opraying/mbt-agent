///|
fn make_in_memory_repo() -> @service_derive.UserRepo {
  let users : Map[Int32, String] = { 1: "Ada", 2: "Grace" }
  @service_derive.UserRepo::{
    tag: "mem",
    find: fn(id) {
      @Effect.defer_(fn() {
        match users.get(id) {
          Some(name) => @Effect.succeed(@service_derive.User::{ id, name, })
          None => @Effect.fail(@service_derive.NotFound(id))
        }
      })
    },
    rename: fn(id, new_name) {
      @Effect.defer_(fn() {
        if users.contains(id) {
          users[id] = new_name
          @Effect.succeed(@service_derive.User::{ id, name: new_name, })
        } else {
          @Effect.fail(@service_derive.NotFound(id))
        }
      })
    },
    count: fn() { @Effect.sync(fn() { users.length() }) },
  }
}

///|
test "@service: ServiceTag id, layer_succeed, and closure forwarding (0/1/2 args + typed error)" {
  assert_eq(@service_derive.UserRepo::service_id(), "test/UserRepo")
  assert_eq(@service_derive.Prefixer::service_id(), "test/Prefixer")

  let repo_layer : @Effect.Layer[
    @Effect.Provided[@service_derive.UserRepo],
    @service_derive.UserError,
    @Effect.NoEnv,
  ] = @service_derive.UserRepo::layer_succeed(make_in_memory_repo())

  let prog : @Effect.Effect[
    (String, String, String, Int32, Bool),
    @service_derive.UserError,
    @Effect.Provided[@service_derive.UserRepo],
  ] = @Effect.gen(g => {
    let raw = @service_derive.user_repo().bind(g)
    let found = @service_derive.UserRepo::find_(1).bind(g)
    let renamed = @service_derive.UserRepo::rename_(2, "Grace Hopper").bind(g)
    let total = @service_derive.UserRepo::count_().from_infallible().bind(g)
    let missing_ok = @service_derive.UserRepo::find_(99).bind(g) catch {
      @service_derive.NotFound(99) =>
        @service_derive.User::{ id: 99, name: "missing", }
      other => raise other
    }
    (raw.tag, found.name, renamed.name, total, missing_ok.name == "missing")
  })
  assert_eq(
    prog.provide_layer(repo_layer).run_sync(),
    ("mem", "Ada", "Grace Hopper", 2, true),
  )
}

///|
fn[
  R : @service_derive.HasUserRepo + @service_derive.HasPrefixer + @FileSystem.HasFileSystem + @Effect.HasScope,
] run_app_workflow(
  released : Array[String],
) -> @Effect.Effect[String, Error, R] {
  @Effect.gen(g => {
    let _ = @Effect.acquire_release(@Effect.succeed("lease"), fn(tag) {
      @Effect.sync(fn() { released.push(tag) })
    }).bind(g)
    let u = @service_derive.UserRepo::find_(1).bind_other(g)
    let stamped = @service_derive.Prefixer::stamp_(u.name)
      .from_infallible()
      .bind(g)
    let raw_pfx = @service_derive.prefixer().bind(g).raw_prefix()
    let fs = @FileSystem.file_system().bind(g)
    fs.write_file_string("/out.txt", stamped).bind_other(g)
    let on_disk = fs.read_file_string("/out.txt").bind_other(g)
    "\{raw_pfx}|\{on_disk}"
  })
}

///|
test "@service layer(make) and @env with local + cross-package FileSystem and Scope capabilities" {
  let released : Array[String] = []
  let fs = @FileSystem.memory(files={ "/cfg/prefix.txt": "holt" })
  let fs_layer : @Effect.Layer[
    @Effect.Provided[@FileSystem.FileSystem],
    Error,
    @Effect.NoEnv,
  ] = @FileSystem.layer(fs)
  let repo_layer : @Effect.Layer[
    @Effect.Provided[@service_derive.UserRepo],
    Error,
    @Effect.NoEnv,
  ] = @service_derive.UserRepo::layer(@Effect.sync(make_in_memory_repo))
  // Effectful layer built by reading from @FileSystem.FileSystem!
  let prefixer_layer : @Effect.Layer[
    @Effect.Provided[@service_derive.Prefixer],
    Error,
    @Effect.Provided[@FileSystem.FileSystem],
  ] = @service_derive.Prefixer::layer(
    @Effect.gen(g => {
      let fs = @FileSystem.file_system().bind(g)
      let pfx = fs.read_file_string("/cfg/prefix.txt").bind_other(g)
      @service_derive.Prefixer::new(pfx)
    }),
  )
  let runtime_layer : @Effect.Layer[
    @service_derive.RuntimeEnv,
    Error,
    @Effect.NoEnv,
  ] = @Effect.Layer::merge3(
    repo_layer,
    prefixer_layer.provide(fs_layer),
    fs_layer,
    fn(repo, prefixer, fs) {
      @service_derive.RuntimeEnv::{ repo, prefixer, fs, }
    },
  )

  let scoped_prog : @Effect.Effect[String, Error, @service_derive.RuntimeEnv] = run_app_workflow(
    released,
  ).scoped_some(fn(
    env : @service_derive.RuntimeEnv,
    scope,
  ) -> @service_derive.AppEnv {
    { repo: env.repo, prefixer: env.prefixer, fs: env.fs, scope, }
  })
  assert_eq(
    scoped_prog.provide_layer(runtime_layer).run_sync(),
    "holt|holt:Ada",
  )
  assert_eq(released, ["lease"])
}

///|
#external
priv type JsObj

///|
#module("node:fs")
extern "js" fn fs_mkdtemp_sync(prefix : String) -> String = "mkdtempSync"

///|
#module("node:fs")
extern "js" fn fs_write_file_sync(path : String, data : String) -> Unit = "writeFileSync"

///|
#module("node:os")
extern "js" fn os_tmpdir() -> String = "tmpdir"

///|
#module("node:child_process")
extern "js" fn cp_spawn_sync(cmd : String, args : FixedArray[String]) -> JsObj = "spawnSync"

///|
extern "js" fn run_gen_service_case(
  mkdtemp_fn : (String) -> String,
  write_fn : (String, String) -> Unit,
  tmpdir_fn : () -> String,
  spawn_fn : (String, FixedArray[String]) -> JsObj,
  mbt_source : String,
  extra_flag : String,
) -> String =
  #| (mkdtempFn, writeFn, tmpdirFn, spawnFn, mbtSource, extraFlag) => {
  #|   const dir = mkdtempFn(tmpdirFn() + "/gen-service-neg-");
  #|   try {
  #|     writeFn(dir + "/moon.pkg", 'import {\n  "opraying/effect/Effect",\n}\nsupported_targets = "js"\n');
  #|     writeFn(dir + "/svc.mbt", mbtSource);
  #|     const argv = extraFlag ? ["scripts/gen-service.mjs", dir, extraFlag] : ["scripts/gen-service.mjs", dir];
  #|     const r = spawnFn("node", argv);
  #|     const stderr = r.stderr ? String(r.stderr) : "";
  #|     const stdout = r.stdout ? String(r.stdout) : "";
  #|     return String(r.status) + "|" + (stderr + stdout).trim();
  #|   } finally {
  #|     spawnFn("rm", ["-rf", dir]);
  #|   }
  #| }

///|
test "gen-service CLI negative tests: rejects missing id, empty id, generic structs, invalid @env, and stale --check" {
  // 1. Missing id="..." on /// @service
  let missing_id = run_gen_service_case(
    fs_mkdtemp_sync, fs_write_file_sync, os_tmpdir, cp_spawn_sync, "///|\n/// @service\npub(all) struct MissingId {\n  x : Int32\n}\n",
    "",
  )
  assert_true(missing_id.has_prefix("1|"))
  assert_true(missing_id.contains("id="))

  // 2. Empty id="" on /// @service
  let empty_id = run_gen_service_case(
    fs_mkdtemp_sync, fs_write_file_sync, os_tmpdir, cp_spawn_sync, "///|\n/// @service id=\"\"\npub(all) struct EmptyId {\n  x : Int32\n}\n",
    "",
  )
  assert_true(empty_id.has_prefix("1|"))
  assert_true(empty_id.contains("id="))

  // 3. Generic struct on /// @service
  let generic_svc = run_gen_service_case(
    fs_mkdtemp_sync, fs_write_file_sync, os_tmpdir, cp_spawn_sync, "///|\n/// @service id=\"app/Cache\"\npub(all) struct Cache[T] {\n  val : T\n}\n",
    "",
  )
  assert_true(generic_svc.has_prefix("1|"))
  assert_true(generic_svc.contains("generic"))

  // 4. Generic struct on /// @env
  let generic_env = run_gen_service_case(
    fs_mkdtemp_sync, fs_write_file_sync, os_tmpdir, cp_spawn_sync, "///|\n/// @env\npub(all) struct GenEnv[T] {\n  x : @Effect.Provided[T]\n}\n",
    "",
  )
  assert_true(generic_env.has_prefix("1|"))
  assert_true(generic_env.contains("generic"))

  // 5. Non-Provided field in /// @env
  let bad_env = run_gen_service_case(
    fs_mkdtemp_sync, fs_write_file_sync, os_tmpdir, cp_spawn_sync, "///|\n/// @env\npub(all) struct BadEnv {\n  count : Int32\n}\n",
    "",
  )
  assert_true(bad_env.has_prefix("1|"))
  assert_true(bad_env.contains("Provided"))

  // 6. --check fails when services.generated.mbt is missing/stale
  let stale_check = run_gen_service_case(
    fs_mkdtemp_sync, fs_write_file_sync, os_tmpdir, cp_spawn_sync, "///|\n/// @service id=\"app/Ok\"\npub(all) struct OkSvc {\n  x : Int32\n}\n",
    "--check",
  )
  assert_true(stale_check.has_prefix("1|"))
  assert_true(stale_check.contains("out of date"))
}

///|
test "@service keyword-named struct (`Priv`) escapes accessor to `priv_()` and forwards cleanly" {
  assert_eq(@service_derive.Priv::service_id(), "test/Priv")
  let layer : @Effect.Layer[
    @Effect.Provided[@service_derive.Priv],
    @Effect.NoError,
    @Effect.NoEnv,
  ] = @service_derive.Priv::layer_succeed(@service_derive.Priv::{
    check: fn(s) { @Effect.succeed(s == "ok") },
  })
  let prog : @Effect.Effect[
    (Bool, Bool),
    @Effect.NoError,
    @Effect.Provided[@service_derive.Priv],
  ] = @Effect.gen(g => {
    let svc = @service_derive.priv_().bind(g)
    let direct = (svc.check)("ok").relax().bind(g)
    let fwd = @service_derive.Priv::check_("nope").bind(g)
    (direct, fwd)
  })
  assert_eq(prog.provide_layer(layer).run_sync(), (true, false))
}

///|
#module("node:child_process")
extern "js" fn cp_spawn_sync_opts(
  cmd : String,
  args : FixedArray[String],
  opts : JsObj,
) -> JsObj = "spawnSync"

///|
extern "js" fn run_gen_service_env_case(
  mkdtemp_fn : (String) -> String,
  write_fn : (String, String) -> Unit,
  tmpdir_fn : () -> String,
  spawn_fn : (String, FixedArray[String], JsObj) -> JsObj,
  mbt_source : String,
  strip_path : Bool,
) -> String =
  #| (mkdtempFn, writeFn, tmpdirFn, spawnFn, mbtSource, stripPath) => {
  #|   const dir = mkdtempFn(tmpdirFn() + "/gen-service-diag-");
  #|   try {
  #|     writeFn(dir + "/moon.pkg", 'import {\n  "opraying/effect/Effect",\n}\nsupported_targets = "js"\n');
  #|     writeFn(dir + "/svc.mbt", mbtSource);
  #|     const nodeBin = process.execPath;
  #|     const opts = stripPath ? { env: { ...process.env, PATH: "" } } : {};
  #|     const r = spawnFn(nodeBin, ["scripts/gen-service.mjs", dir], opts);
  #|     const stderr = r.stderr ? String(r.stderr) : "";
  #|     const stdout = r.stdout ? String(r.stdout) : "";
  #|     return String(r.status) + "|||" + stderr.trim() + "|||" + stdout.trim();
  #|   } finally {
  #|     spawnFn("/bin/rm", ["-rf", dir], {});
  #|   }
  #| }

///|
test "gen-service CLI: skipped-field diagnostics (stderr) and clean moonfmt spawn error" {
  // 1. Skipped-field diagnostics for all 4 unforwardable shapes, silent on plain data field
  let src =
    #|///|
    #|/// @service id="app/Mixed"
    #|pub(all) struct Mixed {
    #|  label : String
    #|  ok_fn : (Int32) -> @Effect.Effect[Int32, @Effect.NoError, @Effect.NoEnv]
    #|  plain_fn : (Int32) -> String
    #|  eff_val : @Effect.Effect[Int32, @Effect.NoError, @Effect.NoEnv]
    #|  raising_fn : (Int32) -> String raise
    #|  env_fn : (Int32) -> @Effect.Effect[Int32, @Effect.NoError, @Effect.Provided[Mixed]]
    #|}
    #|
  let diag = run_gen_service_env_case(
    fs_mkdtemp_sync, fs_write_file_sync, os_tmpdir, cp_spawn_sync_opts, src, false,
  )
  assert_true(diag.has_prefix("0|||"))
  assert_true(diag.contains("Mixed.plain_fn"))
  assert_true(diag.contains("Mixed.eff_val"))
  assert_true(diag.contains("Mixed.raising_fn"))
  assert_true(diag.contains("Mixed.env_fn"))
  assert_true(!diag.contains("Mixed.label"))
  assert_true(!diag.contains("Mixed.ok_fn"))

  // 2. Missing moonfmt on PATH reports r.error.message cleanly (never "undefinedundefined")
  let no_fmt = run_gen_service_env_case(
    fs_mkdtemp_sync, fs_write_file_sync, os_tmpdir, cp_spawn_sync_opts, "///|\n/// @service id=\"app/Type\"\npub(all) struct Type {\n  x : Int32\n}\n",
    true,
  )
  assert_true(no_fmt.has_prefix("1|||"))
  assert_true(no_fmt.contains("moonfmt"))
  assert_true(no_fmt.contains("ENOENT"))
  assert_true(!no_fmt.contains("undefined"))
}
