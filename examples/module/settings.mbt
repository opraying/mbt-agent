///|
/// @schema
pub(all) struct AgentNote {
  title : String
  score : Int32
}

///|
pub fn note_title(note : AgentNote) -> String {
  note.title
}
