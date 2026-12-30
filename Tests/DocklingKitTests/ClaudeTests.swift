import CoreGraphics
import Foundation
import Testing
@testable import DocklingKit

@Suite struct HookEventTests {
    @Test func keepsTheKindAndDropsTheContent() throws {
        let input = #"{"session_id":"s1","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"echo secret"},"cwd":"/Users/me/private"}"#
        let event = try #require(HookEvent(hookInput: Data(input.utf8)))
        #expect(event == HookEvent("PreToolUse", session: "s1", tool: "Bash"))
        let sent = String(decoding: try JSONEncoder().encode(event), as: UTF8.self)
        #expect(!sent.contains("secret") && !sent.contains("private"))
    }

    @Test func refusesNonsense() {
        #expect(HookEvent(hookInput: Data("hello".utf8)) == nil)
        #expect(HookEvent(hookInput: Data()) == nil)
    }

    @Test func travelsThroughTheSocket() throws {
        let path = "/tmp/dockling-test-\(UUID().uuidString.prefix(8)).sock"
        let handle = try #require(HookSocket.open(at: path))
        defer { close(handle); unlink(path) }
        let event = HookEvent("SubagentStart", session: "s", agent: "a1")
        #expect(HookSocket.send(event, to: path))
        #expect(HookSocket.drain(handle) == [event])
        #expect(HookSocket.drain(handle).isEmpty)
    }

    @Test func sendingWithoutTheAppRunningIsHarmless() {
        #expect(!HookSocket.send(HookEvent("Stop"), to: "/tmp/dockling-nobody-home.sock"))
    }

    @Test func neverReplacesAnOrdinaryFile() throws {
        let path = "/tmp/dockling-file-\(UUID().uuidString.prefix(8))"
        try Data("keep me".utf8).write(to: URL(fileURLWithPath: path))
        defer { unlink(path) }
        #expect(HookSocket.open(at: path) == nil)
        #expect(try String(contentsOfFile: path, encoding: .utf8) == "keep me")
    }
}

@Suite struct ClaudeMindTests {
    func mind(_ events: [HookEvent]) -> ClaudeMind {
        var mind = ClaudeMind()
        for (i, event) in events.enumerated() { mind.receive(event, now: Double(i)) }
        return mind
    }

    @Test(arguments: [
        ("Bash", Act.command), ("Edit", .edit), ("Read", .search), ("WebFetch", .browse), ("Agent", .delegate),
        ("AskUserQuestion", .needsYou), ("mcp__claude-in-chrome__navigate", .browse), ("mcp__db__query", .command), ("TodoWrite", .ponder),
    ]) func toolsHaveTheirOwnActs(_ tool: String, _ act: Act) {
        #expect(mind([HookEvent("UserPromptSubmit", session: "a"), HookEvent("PreToolUse", session: "a", tool: tool)]).act == act)
    }

    @Test func aWholeTurnFromPromptToCelebration() {
        var m = mind([HookEvent("UserPromptSubmit", session: "a")])
        #expect(m.act == .ponder)
        m.receive(HookEvent("Stop", session: "a"), now: 10)
        #expect(m.act == .done)
        m.tidy(now: 20)
        #expect(m.act == nil)
    }

    @Test func aQuestionInOneSessionBeatsWorkInAnother() {
        let m = mind([HookEvent("Notification", session: "a", detail: "permission_prompt"), HookEvent("PreToolUse", session: "b", tool: "Bash")])
        #expect(m.act == .needsYou)
    }

    @Test func answeringTheQuestionGoesBackToWork() {
        let m = mind([HookEvent("Notification", session: "a", detail: "permission_prompt"), HookEvent("PostToolUse", session: "a", tool: "Bash")])
        #expect(m.act == .ponder)
    }

    @Test func helpersComeWorkAndGo() {
        var m = mind([HookEvent("SubagentStart", session: "a", agent: "x"), HookEvent("SubagentStart", session: "a", agent: "y")])
        #expect(m.helpers(now: 3).map(\.id) == ["x", "y"])
        m.receive(HookEvent("SubagentStop", session: "a", agent: "x"), now: 5)
        #expect(m.helpers(now: 5.5).first?.phase == .finished)
        m.tidy(now: 7)
        #expect(m.helpers(now: 7).map(\.id) == ["y"])
    }

    @Test func aHelpersToolsDoNotChangeWhatTheMascotDoes() {
        let m = mind([HookEvent("PreToolUse", session: "a", tool: "Agent"), HookEvent("PreToolUse", session: "a", tool: "Bash", agent: "x")])
        #expect(m.act == .delegate)
    }

    @Test func aStoppedAgentNobodyKnewIsIgnored() {
        #expect(mind([HookEvent("SubagentStop", session: "a", agent: "ghost")]).helpers(now: 1).isEmpty)
    }

    @Test func errorsInterruptsAndSilence() {
        #expect(mind([HookEvent("StopFailure", session: "a", detail: "server_error")]).act == .failed)
        #expect(mind([HookEvent("StopFailure", session: "a", detail: "rate_limit")]).act == .spent)
        #expect(mind([HookEvent("UserPromptSubmit", session: "a"), HookEvent("Interrupt", session: "a")]).act == nil)
        #expect(mind([HookEvent("UserPromptSubmit", session: "a"), HookEvent("SessionEnd", session: "a")]).act == nil)
        var crashed = mind([HookEvent("PreToolUse", session: "a", tool: "Bash"), HookEvent("SubagentStart", session: "a", agent: "x")])
        crashed.tidy(now: 4000)
        crashed.tidy(now: 4010)
        #expect(crashed.act == nil && crashed.helpers(now: 4010).isEmpty && crashed.sessions.isEmpty)
    }
}

@Suite struct DirectorTests {
    let frame: CGFloat = 1.0 / 24

    func run(_ d: inout Director, _ seconds: CGFloat, wanted: Act? = nil, helpers: Int = 0, each: (Director) -> Void = { _ in }) {
        for _ in 0..<Int(seconds / frame) { d.advance(frame, wanted: wanted, helpers: helpers); each(d) }
    }

    @Test(arguments: [1, 2, 3] as [UInt64]) func shufflingShowsVarietyAndStaysOnTheDock(_ seed: UInt64) {
        var d = Director(range: 20...400, seed: seed)
        var seen: Set<Act> = []
        run(&d, 280) { seen.insert($0.act); #expect((20...400).contains($0.x) && $0.altitude >= 0 && $0.altitude <= 26) }
        #expect(seen.intersection(Act.pastimes).count >= 6)
    }

    @Test func fallsAsleepWhenNothingHappensAndWakesForClaude() {
        var d = Director(range: 20...400, seed: 4)
        run(&d, Director.bedtime + 60)
        #expect(d.act == .nap)
        run(&d, 200)
        #expect(d.act == .nap)
        run(&d, 2, wanted: .ponder)
        #expect(d.act == .ponder)
    }

    @Test func aChosenActRepeats() {
        var d = Director(range: 20...400, seed: 5)
        d.choose(.guitar)
        run(&d, 2)
        #expect(d.act == .guitar)
        run(&d, 60)
        #expect(d.act == .guitar)
        d.choose(nil)
        run(&d, 3)
        #expect(d.act != .guitar)
    }

    @Test(arguments: [Act.plane, .balloon, .rocket]) func landsBeforeStartingWork(_ flight: Act) {
        var d = Director(range: 20...400, seed: 6)
        d.choose(flight)
        run(&d, 6)
        #expect(d.altitude > 10)
        run(&d, 5, wanted: .command) { if $0.act != flight { #expect($0.altitude <= 0.5) } }
        #expect(d.act == .command)
        run(&d, 5)
        #expect(d.act == flight)
    }

    @Test func makesRoomForHelpersAndTheMonitor() {
        var d = Director(range: 20...400, seed: 7)
        d.pickUp(); d.carry(toX: 22, altitude: 5); d.drop()
        run(&d, 12, wanted: .command, helpers: 5)
        #expect(d.act == .command && d.x >= 20 + 61)
    }

    @Test func aDockTooNarrowForEveryoneStillWorks() {
        var d = Director(range: 100...120, seed: 8)
        run(&d, 4, wanted: .command, helpers: 5)
        #expect(d.act == .command)
    }

    @Test func canBeCarriedAndDropped() {
        var d = Director(range: 20...400, seed: 9)
        d.pickUp()
        d.carry(toX: 900, altitude: 40)
        run(&d, 1)
        #expect(d.act == .carried && d.altitude == 40)
        d.drop()
        run(&d, 2)
        #expect(d.altitude == 0 && d.x == 400 && d.act != .carried)
    }

    @Test func staysPutWithReducedMotion() {
        var d = Director(range: 20...400, seed: 10)
        d.staysPut = true
        run(&d, 280) { #expect(!$0.act.travels) }
    }
}
