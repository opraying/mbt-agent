// expect: ok
// A `ReferenceTag` has a default value, so reading or overriding it needs no `Provided[S]` capability in `R`: it runs directly in `NoEnv`.

///|
struct Locale(String)

///|
impl @Effect.ReferenceTag for Locale with fn reference_id() {
  "inference/Locale"
}

///|
impl @Effect.ReferenceTag for Locale with fn default_value() {
  Locale("en")
}

///|
fn case() -> String raise {
  let e : @Effect.Effect[String, E1, @Effect.NoEnv] = @Effect.reference()
    .map(fn(l : Locale) { l.0 })
    .provide_reference(Locale("zh-CN"))
  e.run_sync()
}
