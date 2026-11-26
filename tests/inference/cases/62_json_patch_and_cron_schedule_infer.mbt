// expect: ok

///|
fn[R : HasLog] patch_with_cron_retry(
  before : Array[Int],
  after : Array[Int],
) -> @Effect.Effect[Array[Int], Error, R] {
  let s = @Schema.array_of(@Schema.int())
  @Effect.gen(g => {
    g.bind(log("diff"))
    let patch = g.bind(@Data.JsonPatch::diff_schema(s, before, after))
    g.bind(patch.apply_schema(s, before))
  })
  |> @Schedule.retry(@Schedule.Schedule::cron("*/5 * * * *"))
}
