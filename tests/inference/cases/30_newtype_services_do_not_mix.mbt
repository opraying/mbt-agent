// expect: error 4014 Mismatch
// Providing the replica where the primary is required is a type error: Provided[ReplicaDb] is not Provided[PrimaryDb].

///|
struct PrimaryDb(Db)

///|
struct ReplicaDb(Db)

///|
impl @Effect.ServiceTag for PrimaryDb with fn service_id() {
  "inference/PrimaryDb"
}

///|
impl @Effect.ServiceTag for ReplicaDb with fn service_id() {
  "inference/ReplicaDb"
}

///|
trait HasPrimaryDb {
  fn primary_cap(Self) -> @Effect.Provided[PrimaryDb]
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
impl HasPrimaryDb for PrimaryOnly with fn primary_cap(self) {
  self.primary
}

///|
fn[R0] case(db : Db) -> @Effect.Effect[Int32, E1, R0] {
  let e : @Effect.Effect[Int32, E1, PrimaryOnly] = primary().map(d => d.n)
  e.provide_service(ReplicaDb(db), fn(primary) -> PrimaryOnly { { primary, } })
}
