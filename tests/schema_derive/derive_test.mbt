///|
fn[T] ok(e : @Effect.Effect[T, @Schema.SchemaError, @Effect.NoEnv]) -> T {
  e.run_sync() catch {
    err => abort("schema: \{err}")
  }
}

///|
test "derived struct: keys, renamed key, absent keys, nested records and arrays" {
  let profiles = @Schema.from_json_string(@schema_derive.profile_schema())
  let text = "{\"id\":1,\"displayName\":\"Ada\",\"score\":9.5,\"tags\":[\"a\",\"b\"],\"history\":[{\"x\":1,\"y\":2}],\"home\":{\"x\":0.5,\"y\":-1},\"verified\":true}"
  let p = ok(profiles.decode(text))
  assert_eq(p.id, 1)
  assert_eq(p.name, "Ada")
  assert_true(p.nick is None)
  assert_true(p.score is Some(9.5))
  assert_eq(p.tags.length(), 2)
  assert_eq(p.history.length(), 1)
  assert_eq(p.history[0].y, 2.0)
  assert_eq(p.home.x, 0.5)
  assert_true(p.verified)
  assert_eq(ok(profiles.encode(p)), text)
  // A struct literal written in MoonBit encodes the same way.
  let q : @schema_derive.Profile = { ..p, nick: Some("countess"), score: None, }
  assert_eq(
    ok(profiles.encode(q)),
    "{\"id\":1,\"displayName\":\"Ada\",\"nick\":\"countess\",\"tags\":[\"a\",\"b\"],\"history\":[{\"x\":1,\"y\":2}],\"home\":{\"x\":0.5,\"y\":-1},\"verified\":true}",
  )
  let missing : @Effect.Effect[
    @schema_derive.Profile,
    @Schema.SchemaError,
    @Effect.NoEnv,
  ] = profiles.decode("{\"id\":1,\"name\":\"Ada\"}")
  assert_true(missing.run_sync_exit() is Failure(Fail(_)))
}

///|
test "derived enum: tags, renamed tag, payload labels, nested enums in options" {
  let shapes = @Schema.from_json_string(
    @Schema.array_of(@schema_derive.shape_schema()),
  )
  let text = "[{\"_tag\":\"Dot\"},{\"_tag\":\"Circle\",\"center\":{\"x\":1,\"y\":1},\"radius\":2.5},{\"_tag\":\"polygon\",\"points\":[{\"x\":0,\"y\":0},{\"x\":1,\"y\":0}]},{\"_tag\":\"polygon\",\"points\":[],\"label\":\"empty\"}]"
  let list = ok(shapes.decode(text))
  assert_true(list[0] is Dot)
  assert_true(list[1] is Circle(center={ x: 1.0, y: 1.0, }, radius=2.5))
  assert_true(list[2] is Polygon(points~, label=None) && points.length() == 2)
  assert_true(list[3] is Polygon(points=[], label=Some("empty")))
  assert_eq(ok(shapes.encode(list)), text)
  // A one-constructor enum, holding `Shape?` values: null on the wire inside a container.
  let wrappers = @Schema.from_json_string(@schema_derive.wrapper_schema())
  let w = ok(
    wrappers.decode(
      "{\"_tag\":\"Wrapper\",\"shapes\":[null,{\"_tag\":\"Dot\"}]}",
    ),
  )
  let Wrapper(shapes=inner) = w
  assert_true(inner[0] is None)
  assert_true(inner[1] is Some(Dot))
  assert_eq(
    ok(wrappers.encode(Wrapper(shapes=[Some(Dot), None]))),
    "{\"_tag\":\"Wrapper\",\"shapes\":[{\"_tag\":\"Dot\"},null]}",
  )
  assert_true(
    @schema_derive.shape_schema().to_json_schema().contains("\"polygon\""),
  )
}

///|
test "derived tuple and Map[String, V] fields" {
  let codec = @Schema.from_json_string(@schema_derive.matrix_meta_schema())
  let m = ok(
    codec.decode("{\"dims\":[3,4],\"labels\":{\"x\":\"col\",\"y\":\"row\"}}"),
  )
  assert_eq(m.dims, (3, 4))
  assert_eq(m.labels.get("x"), Some("col"))
  assert_eq(m.labels.get("y"), Some("row"))
}

///|
test "derived Int64, Bytes, Json, and 4-tuple fields" {
  let schema = @schema_derive.telemetry_packet_schema()
  let meta_json : Json = { "env": "prod", "ok": true }
  let pkt : @schema_derive.TelemetryPacket = {
    seq: 9223372036854775807L,
    payload: b"\xde\xad\xbe\xef",
    meta: meta_json,
    sample: (42, "cpu", true, 0.875),
  }
  let wire = ok(schema.encode_json(pkt))
  assert_true(wire.contains("\"9223372036854775807\""))
  let decoded = ok(schema.decode_json(wire))
  assert_eq(decoded.seq, 9223372036854775807L)
  assert_eq(decoded.payload, b"\xde\xad\xbe\xef")
  assert_eq(decoded.meta, meta_json)
  assert_eq(decoded.sample, (42, "cpu", true, 0.875))
}

///|
test "derived suberror: tagged union JSON codec and automatic @Interop.TaggedError" {
  let codec = @Schema.from_json_string(@schema_derive.api_error_schema())
  let err_nf : @schema_derive.ApiError = NotFound(resource="repo", id=404)
  let json = ok(codec.encode(err_nf))
  assert_eq(json, "{\"_tag\":\"NotFound\",\"resource\":\"repo\",\"id\":404}")
  let back = ok(codec.decode(json))
  assert_true(back is NotFound(resource="repo", id=404))
  let maint = ok(codec.decode("{\"_tag\":\"Maintenance\"}"))
  assert_true(maint is Maintenance)

  // Automatic @Interop.TaggedError impl allows Effect::catch_tag without extra boilerplate
  let prog : @Effect.Effect[
    String,
    @Interop.Tagged[@schema_derive.ApiError],
    @Effect.NoEnv,
  ] = @Interop.tagged(@Effect.fail(err_nf))
  guard prog.run_sync_exit() is Failure(Fail(te)) else {
    abort("expected tagged failure")
  }
  assert_eq(@Effect.tag_of(te), Some("NotFound"))
  let recovered = prog.catch_tag("NotFound", tagged => {
      let inner = tagged.inner()
      match inner {
        NotFound(resource~, id~) => @Effect.succeed("\{resource}:\{id}")
        _ => @Effect.succeed("other")
      }
    })
    |> @Interop.untag
  assert_eq(recovered.run_sync(), "repo:404")
  assert_eq(@Effect.tag_of(recovered.run_sync_exit()), None)
}
