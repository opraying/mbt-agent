///|
pub(all) struct AgentNote {
  title : String
  score : Int32
}

///|
#export_name("note_title")
pub fn note_title(note : AgentNote) -> String {
  note.title
}

///|
/// Band a score with a pattern. Negative scores stay low; zero is empty.
#export_name("note_band")
pub fn note_band(note : AgentNote) -> String {
  match note.score {
    0 => "empty"
    n if n < 0 => "low"
    _ => note.title
  }
}
