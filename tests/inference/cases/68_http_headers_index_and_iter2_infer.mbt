// expect: ok

///|
fn http_headers_and_json_body_infer() -> (
  String?,
  Array[String],
  @Http.HttpClientRequest,
) {
  let hs = @Http.Headers::from_pairs([
    ("X-Trace", "abc"),
    ("Accept", "application/json"),
  ])
  let keys : Array[String] = []
  for k, _v in hs.iter2() {
    keys.push(k)
  }
  let payload : Json = { "workspace": "holt", "panes": [1, 2] }
  let req = @Http.HttpClientRequest::post("https://example.test/sync").body_json_value(
    payload,
  )
  (hs["x-trace"], keys, req)
}
