// expect: ok
// Two services of one shape are two one-field tuple structs (the bare value in JS), each with its own id. Providing the right one checks.

///|
struct PrimaryDb(Db)

///|
struct ReplicaDb(Db)

///|
impl @Effect.ServiceTag for PrimaryDb with service_id() {
  "inference/PrimaryDb"
}

///|
impl @Effect.ServiceTag for ReplicaDb with service_id() {
  "inference/ReplicaDb"
}

///|
trait HasPrimaryDb {
  primary_cap(Self) -> @Effect.Provided[PrimaryDb]
}

///|
fn[R : HasPrimaryDb, E] primary() -> @Effect.Effect[Db, E, R] {
  @Effect.service(HasPrimaryDb::primary_cap).map(p => p.0)
}

///|
struct PrimaryOnly {
  primary : @Effect.Provided[PrimaryDb]
}

///|
impl HasPrimaryDb for PrimaryOnly with primary_cap(self) {
  self.primary
}

///|
fn[R0] case(db : Db) -> @Effect.Effect[Int, E1, R0] {
  let e : @Effect.Effect[Int, E1, PrimaryOnly] = primary().map(d => d.n)
  e.provide_service(PrimaryDb(db), fn(primary) -> PrimaryOnly { { primary, } })
}
