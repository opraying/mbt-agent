// expect: ok

///|
fn cli_infers() -> @Cli.Command[E1, AppDeps] {
  let host = @Cli.Flag::string("host").with_default("127.0.0.1")
  let port = @Cli.Flag::int("port").optional()
  @Cli.Command::make2("serve", host.param(), port.param(), fn(h, p) {
    let resolved = p.unwrap_or(8080)
    log("\{h}:\{resolved}")
  })
}
