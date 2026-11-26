// expect: ok
// Record builders take `make` first: it fixes T, so the field getters are un-annotated arrows.

///|
struct Pair {
  left : Int32
  right : String?
}

///|
fn case() -> @Schema.Schema[Pair, @Schema.Wire] {
  @Schema.struct2(
    fn(left, right) { Pair::{ left, right, } },
    @Schema.field("left", @Schema.int(), p => p.left),
    @Schema.optional_field("right", @Schema.string(), p => p.right),
  )
}
