// expect: ok

///|
fn[R : HasLog] build_cli_app() -> @Cli.Command[E1, R] {
  let name_flag = @Cli.Flag::string("name").with_default("world")
  let count_flag = @Cli.Flag::int("count").with_default(1)
  let greet = @Cli.CommandSpec::make2(
      "greet",
      name_flag.param(),
      count_flag.param(),
    )
    .with_description("Greet user")
    .with_alias("hi")
    .with_handler(fn(cfg) {
      let (name, count) = cfg
      log("\{name}:\{count}")
    })
  let ping = @Cli.Command::make("ping")
    .with_alias("p")
    .with_handler(fn() { log("pong") })
  @Cli.Command::make("app").with_subcommands_view([greet, ping])
}
