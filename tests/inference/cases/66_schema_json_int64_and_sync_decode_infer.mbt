// expect: ok

///|
fn roundtrip_quad_sync() -> (Int64, Bytes, Json, String) raise @Schema.SchemaError {
  @Schema.tuple4(
    @Schema.int64(),
    @Schema.bytes_base64(),
    @Schema.json(),
    @Schema.string(),
  ).decode_json_value_sync({ "x": 1 })
}

///|
fn[R] encode_quad_effect(
  quad : (Int64, Bytes, Json, String),
) -> @Effect.Effect[Json, @Schema.SchemaError, R] {
  @Schema.tuple4(
    @Schema.int64(),
    @Schema.bytes_base64(),
    @Schema.json(),
    @Schema.string(),
  ).encode_json_value(quad)
}
