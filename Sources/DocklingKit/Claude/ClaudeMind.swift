import CoreGraphics

/// Follows Claude Code's sessions from their hook events and says what the mascot should act out.
public struct ClaudeMind: Sendable {
    struct Crew: Sendable { var id: String; var look: Int; var born: Double; var heard: Double; var finished: Double? }
    struct Session: Sendable {
        var act: Act?
        /// When a passing act such as a celebration is over.
        var until: Double?
        var changed = 0.0
        var heard = 0.0
        var isWorking = false
        var crew: [Crew] = []
    }

    /// A session or helper that has been silent this long is taken to be gone. Long commands are common, so be patient.
    static let patience = 1800.0

    private(set) var sessions: [String: Session] = [:]
    private var nextLook = 0

    public init() {}

    public static func act(forTool tool: String) -> Act {
        switch tool {
        case "Bash", "BashOutput", "KillShell", "PowerShell", "Monitor", "TaskOutput": return .command
        case "Edit", "Write", "MultiEdit", "NotebookEdit": return .edit
        case "Read", "Grep", "Glob", "LS", "LSP", "ToolSearch", "Skill": return .search
        case "WebFetch", "WebSearch": return .browse
        case "Agent", "Task", "SendMessage", "Workflow": return .delegate
        case "AskUserQuestion", "ExitPlanMode": return .needsYou
        default:
            let name = tool.lowercased()
            if name.contains("chrome") || name.contains("browser") || name.contains("playwright") { return .browse }
            return name.hasPrefix("mcp__") ? .command : .ponder
        }
    }

    public mutating func receive(_ event: HookEvent, now: Double) {
        if event.name == "SessionEnd" { sessions[event.session] = nil; return }
        var s = sessions[event.session] ?? Session()
        s.heard = now
        func set(_ act: Act?, for seconds: Double? = nil, working: Bool) {
            s.act = act; s.until = seconds.map { now + $0 }; s.changed = now; s.isWorking = working
        }

        if let agent = event.agent, event.name != "Notification" {
            let index = s.crew.firstIndex { $0.id == agent }
            switch event.name {
            case "SubagentStop": if let index, s.crew[index].finished == nil { s.crew[index].finished = now }
            case "SubagentStart", "PreToolUse":
                if let index {
                    s.crew[index].heard = now
                    if s.crew[index].finished != nil { s.crew[index].finished = nil; s.crew[index].born = now }
                } else {
                    s.crew.append(Crew(id: agent, look: nextLook, born: now, heard: now))
                    nextLook += 1
                }
            default: if let index { s.crew[index].heard = now }
            }
            sessions[event.session] = s
            return
        }

        switch event.name {
        case "SessionStart": if event.detail != "compact" { set(.hello, for: 2.4, working: false) }
        case "UserPromptSubmit", "PostToolUse", "PostToolUseFailure": set(.ponder, working: true)
        case "PreToolUse": set(Self.act(forTool: event.tool ?? ""), working: true)
        case "Notification":
            let asks = ["permission_prompt", "elicitation_dialog", "elicitation_url_dialog", "agent_needs_input"]
            if asks.contains(event.detail ?? "") { set(.needsYou, working: s.isWorking) }
        case "PreCompact": set(.compact, working: s.isWorking)
        case "PostCompact": set(s.isWorking ? .ponder : nil, working: s.isWorking)
        case "Stop": set(.done, for: 4, working: false)
        case "StopFailure":
            if ["rate_limit", "billing_error"].contains(event.detail ?? "") { set(.spent, for: 5 * 3600, working: false) }
            else { set(.failed, for: 7, working: false) }
        case "Interrupt": set(nil, working: false)
        default: break
        }
        sessions[event.session] = s
    }

    /// Lets passing acts end and forgets sessions and helpers that went silent.
    public mutating func tidy(now: Double) {
        for (id, var s) in sessions {
            if let until = s.until, now >= until { s.act = nil; s.until = nil }
            if s.until == nil && now - s.heard > Self.patience { s.act = nil }
            for i in s.crew.indices where s.crew[i].finished == nil && now - max(s.crew[i].heard, s.heard) > Self.patience { s.crew[i].finished = now }
            s.crew.removeAll { $0.finished.map { now - $0 >= Double(Scene.farewell) } ?? false }
            sessions[id] = s.act == nil && s.crew.isEmpty && now - s.heard > Self.patience ? nil : s
        }
    }

    /// What to act out, or nil when Claude is not doing anything. A question for the user comes before all else.
    public var act: Act? {
        let busy = sessions.values.filter { $0.act != nil }
        if busy.contains(where: { $0.act == .needsYou }) { return .needsYou }
        let awake = busy.filter { $0.act != .spent }
        return (awake.isEmpty ? busy : awake).max { $0.changed < $1.changed }?.act
    }

    public func helpers(now: Double) -> [Helper] {
        sessions.values.flatMap(\.crew).sorted { ($0.born, $0.look) < ($1.born, $1.look) }.map {
            Helper(id: $0.id, look: $0.look, phase: $0.finished == nil ? .working : .finished, age: CGFloat(now - ($0.finished ?? $0.born)))
        }
    }
}
