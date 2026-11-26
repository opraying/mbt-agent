// The only hand-written TypeScript in this repository.
import { note_title } from "./dist/settings.js"

const title = note_title({ title: "agent", score: 1 })
if (title !== "agent") throw new Error("note_title")
console.log("module consumer: ok")
