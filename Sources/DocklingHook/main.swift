// Run by Claude Code on its hook events. Passes the kind of event on to Dockling and always succeeds, so it can
// never get in Claude Code's way.
import DocklingKit
import Foundation

let input = FileHandle.standardInput.readDataToEndOfFile()
if let event = HookEvent(hookInput: input) { HookSocket.send(event) }
exit(0)
