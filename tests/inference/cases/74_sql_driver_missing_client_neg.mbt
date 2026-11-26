// expect: error 4018 does not implement trait
// Missing SqlClient provider must be rejected when @Sql.sql_client() requires NoEnv without a driver layer.

///|
fn case_sql_missing() -> @Effect.Effect[
  @Sql.SqlClient,
  @Sql.SqlError,
  @Effect.NoEnv,
] {
  @Sql.sql_client()
}
