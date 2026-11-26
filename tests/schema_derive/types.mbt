///|
/// A point: every field a plain number.
/// @schema
pub(all) struct Point {
  x : Double
  y : Double
}

///|
/// @schema
pub(all) struct Profile {
  id : Int32
  /// @schema.key "displayName"
  name : String
  nick : String?
  score : Double?
  tags : FixedArray[String]
  history : Array[Point]
  home : Point
  verified : Bool
}

///|
/// @schema
pub(all) enum Shape {
  Dot
  Circle(center~ : Point, radius~ : Double)
  /// @schema.key "polygon"
  Polygon(points~ : Array[Point], label~ : String?)
  Owned(owner~ : Profile)
}

///|
/// @schema
pub(all) enum Wrapper {
  Wrapper(shapes~ : FixedArray[Shape?])
}

///|
/// @schema
pub(all) struct MatrixMeta {
  dims : (Int32, Int32)
  labels : Map[String, String]
}

///|
/// @schema
pub(all) struct TelemetryPacket {
  seq : Int64
  payload : Bytes
  meta : Json
  sample : (Int32, String, Bool, Double)
}

///|
/// @schema
pub(all) suberror ApiError {
  NotFound(resource~ : String, id~ : Int32)
  RateLimited(retry_after_ms~ : Int32)
  Maintenance
}
