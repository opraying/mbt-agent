// The only hand-written TypeScript in this repository.
import { note_band, note_title } from "./dist/settings.js"

const title = note_title({ title: "agent", score: 1 })
if (title !== "agent") throw new Error("note_title")
const band = note_band({ title: "agent", score: 1 })
if (band !== "agent") throw new Error("note_band")
const empty = note_band({ title: "agent", score: 0 })
if (empty !== "empty") throw new Error("note_band empty")
console.log("module consumer: ok")
