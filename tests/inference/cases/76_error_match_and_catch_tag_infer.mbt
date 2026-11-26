// expect: ok
// Effect::match_, catch_cause, catch_defect, catch_tag, and tag_of infer cleanly without annotations.

///|
fn case_error_match_and_tag(
  n : Int32,
) -> @Effect.Effect[String, @Effect.NoError, @Effect.NoEnv] {
  f1(n)
  .catch_tag("E1", _ => @Effect.succeed(0))
  .catch_defect(d => @Effect.succeed(d.message().length()))
  .catch_cause(c => {
    match c {
      Fail(_) => @Effect.fail(A1)
      Die(_) => @Effect.succeed(-2)
      Interrupt => @Effect.succeed(-3)
    }
  })
  .match_(on_failure=_ => "err", on_success=v => "ok:\{v}")
}
