// expect: error 4014 Mismatch
// A field whose schema does not match the constructor argument is a compile error: the schema cannot drift from the type.

///|
struct Pair {
  left : Int32
  right : String?
}

///|
fn case() -> @Schema.Schema[Pair, @Schema.Wire] {
  @Schema.struct2(
    fn(left, right) { Pair::{ left, right, } },
    @Schema.field("left", @Schema.string(), p => p.left),
    @Schema.optional_field("right", @Schema.string(), p => p.right),
  )
}
