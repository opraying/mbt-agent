// expect: error 4056 has been defined
// CLOSED (was a loophole in round 1): there are no key values, the id comes from the ServiceTag impl of the type, and a type has one impl. A second id for Db is a compile error.

///|
impl @Effect.ServiceTag for Db with fn service_id() {
  "inference/OtherDb"
}
