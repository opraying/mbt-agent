// expect: ok
// @Net types and Dns.layerStatic discharge cleanly.

///|
fn case_net(host : String) -> Bool {
  let ip = @Net.address_ip_from_string_unsafe(host)
  let s = ip.format_ip()
  s == host
}
