// expect: ok
// Generated Result[InetAddress, NetAddressError] supports native pattern matching and from_result.

///|
fn case_net_result_match(
  s : String,
) -> @Effect.Effect[String, @Net.NetAddressError, @Effect.NoEnv] {
  let res = @Net.dns_name_server_from_string(s)
  let ok = match res {
    Ok(addr) => @Effect.succeed(addr.format_inet())
    Err(err) => @Effect.fail(err)
  }
  ok
}
