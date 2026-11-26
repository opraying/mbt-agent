// expect: ok

///|
fn configure_http_client(base : @Http.HttpClient) -> @Http.HttpClient {
  base
  .map_request(fn(r) { r.prepend_url("https://api.example.test") })
  .map_request_effect(fn(r) { @Effect.succeed(r.accept_json()) })
  .tap_request(fn(_r) { @Effect.succeed(()) })
  .filter_status_ok()
  .filter_status(fn(code) { code >= 200 && code < 300 })
  .retry_transient(
    schedule=@Schedule.Schedule::exponential(50),
    times=3,
    retry_on=@Http.RetryOn::ErrorsAndResponses,
    while_=fn(e) {
      let @Http.HttpClientError(reason~, ..) = e
      reason == @Http.Transport
    },
  )
  .retry_transient_with(
    @Schedule.Schedule::recurs(2),
    retry_on=@Http.RetryOn::ErrorsOnly,
  )
}
