// expect: ok
// @SqlPg.layer_url discharges @Sql.HasSqlClient via @Sql.SqlClient.

///|
fn[A] case_sql_pg(
  prog : @Effect.Effect[A, @Sql.SqlError, @Effect.Provided[@Sql.SqlClient]],
  url : @Providers.Redacted[String],
) -> @Effect.Effect[A, @Sql.SqlError, @Effect.NoEnv] {
  prog.provide_layer(@SqlPg.layer_url(url))
}
