// expect: ok

///|
fn[R : @Sql.HasSqlClient] query_heterogeneous_params(
  note : String?,
) -> @Effect.Effect[Array[@Sql.SqlParam], @Sql.SqlError, R] {
  @Effect.gen(g => {
    let db = g.bind(@Sql.sql_client())
    let rows = g.bind(
      db.query_with(
        "SELECT id, note FROM items WHERE id = ? AND active = ? AND note = ?",
        [42, true, note],
      ),
    )
    rows.map(r => r["id"])
  })
}
