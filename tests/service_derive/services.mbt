///|
pub(all) struct User {
  id : Int32
  name : String
}

///|
pub(all) suberror UserError {
  NotFound(Int32)
}

///|
/// A derived service with 0-arg, 1-arg, and 2-arg Effect closure fields plus a plain data field.
/// @service id="test/UserRepo"
pub(all) struct UserRepo {
  tag : String
  find : (Int32) -> @Effect.Effect[User, UserError, @Effect.NoEnv]
  rename : (Int32, String) -> @Effect.Effect[User, UserError, @Effect.NoEnv]
  count : () -> @Effect.Effect[Int32, @Effect.NoError, @Effect.NoEnv]
}

///|
/// A `pub struct` derived service (with a private internal field that must not be forwarded).
/// @service id="test/Prefixer"
pub struct Prefixer {
  priv secret_prefix : String
  stamp : (String) -> @Effect.Effect[String, @Effect.NoError, @Effect.NoEnv]
}

///|
/// Construct a `Prefixer` service value.
///
/// - **Extension**: Test fixture constructor for `scripts/gen-service.mjs`.
pub fn Prefixer::new(prefix : String) -> Prefixer {
  Prefixer::{
    secret_prefix: prefix,
    stamp: fn(msg) { @Effect.succeed(prefix + ":" + msg) },
  }
}

///|
/// Read the private prefix field for testing.
///
/// - **Extension**: Test fixture accessor for `scripts/gen-service.mjs`.
pub fn Prefixer::raw_prefix(self : Prefixer) -> String {
  self.secret_prefix
}

///|
/// Combined environment bundling local `@service` types and cross-package capabilities.
/// @env
pub(all) struct AppEnv {
  repo : @Effect.Provided[UserRepo]
  prefixer : @Effect.Provided[Prefixer]
  fs : @Effect.Provided[@FileSystem.FileSystem]
  scope : @Effect.Provided[@Effect.Scope]
}

///|
/// Keyword-named service struct (`Priv` -> `priv_()` accessor) exercising reserved-identifier escaping.
/// @service id="test/Priv"
pub(all) struct Priv {
  check : (String) -> @Effect.Effect[Bool, @Effect.NoError, @Effect.NoEnv]
}

///|
/// Non-scoped subset environment used after discharging `Scope`.
/// @env
pub(all) struct RuntimeEnv {
  repo : @Effect.Provided[UserRepo]
  prefixer : @Effect.Provided[Prefixer]
  fs : @Effect.Provided[@FileSystem.FileSystem]
}
