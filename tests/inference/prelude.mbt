///|
suberror E1 {
  A1
}

///|
suberror E2 {
  A2
}

///|
struct Db {
  n : Int
}

///|
struct Log {
  lines : Array[String]
}

///|
impl @Effect.ServiceTag for Db with service_id() {
  "inference/Db"
}

///|
impl @Effect.ServiceTag for Log with service_id() {
  "inference/Log"
}

///|
/// A requirement: a trait whose method extracts the proof from the
/// environment.
trait HasDb {
  db_cap(Self) -> @Effect.Provided[Db]
}

///|
trait HasLog {
  log_cap(Self) -> @Effect.Provided[Log]
}

///|
fn[R : HasDb, E] db() -> @Effect.Effect[Db, E, R] {
  @Effect.service(HasDb::db_cap)
}

///|
fn[R : HasLog, E] log(s : String) -> @Effect.Effect[Unit, E, R] {
  @Effect.service(HasLog::log_cap).map(l => l.lines.push(s))
}

///|
/// A concrete environment: `Db | Log`. Never constructed at run time.
struct AppDeps {
  db : @Effect.Provided[Db]
  log : @Effect.Provided[Log]
}

///|
impl HasDb for AppDeps with db_cap(self) {
  self.db
}

///|
impl HasLog for AppDeps with log_cap(self) {
  self.log
}

///|
fn[R] f1(x : Int) -> @Effect.Effect[Int, E1, R] {
  if x > 0 { @Effect.succeed(x) } else { @Effect.fail(A1) }
}

///|
fn[R] f2(x : Int) -> @Effect.Effect[String, E2, R] {
  if x > 0 { @Effect.succeed("s") } else { @Effect.fail(A2) }
}

///|
fn[R : HasDb + HasLog] both(x : Int) -> @Effect.Effect[Int, E1, R] {
  @Effect.gen(g => {
    g.bind(log("both"))
    g.bind(f1(x)) + g.bind(db()).n
  })
}