// expect: error 4018 HasLog

///|
fn[R : HasLog] logged_cmd() -> @Cli.Command[@Effect.NoError, R] {
  let f = @Cli.Flag::string("msg")
  @Cli.CommandSpec::make1("say", f.param()).with_handler(fn(msg) { log(msg) })
}

///|
fn missing_log_for_cli_cmd() -> @Effect.Effect[Unit, Error, @Effect.NoEnv] {
  logged_cmd().run_with_args(version="1.0.0", ["--msg", "hi"])
}
