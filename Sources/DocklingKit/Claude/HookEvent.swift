import Foundation

/// The little that is kept from a Claude Code hook: what kind of thing happened, never what was written.
public struct HookEvent: Codable, Sendable, Equatable {
    public var name: String
    public var session: String
    public var tool: String?
    public var agent: String?
    /// The kind of notification, error or session start.
    public var detail: String?

    public init(_ name: String, session: String = "", tool: String? = nil, agent: String? = nil, detail: String? = nil) {
        self.name = name; self.session = session; self.tool = tool; self.agent = agent; self.detail = detail
    }

    /// Picks the few fields that matter out of the JSON Claude Code gives a hook. Everything else is dropped here.
    public init?(hookInput: Data) {
        guard let json = try? JSONSerialization.jsonObject(with: hookInput) as? [String: Any],
              let name = json["hook_event_name"] as? String else { return nil }
        func text(_ key: String) -> String? {
            (json[key] as? String).flatMap { $0.isEmpty ? nil : String($0.prefix(120)) }
        }
        let detail: String? = switch name {
        case "Notification": text("notification_type")
        case "StopFailure": text("error")
        case "SessionStart": text("source")
        default: nil
        }
        self.init(name, session: text("session_id") ?? "", tool: text("tool_name"), agent: text("agent_id"), detail: detail)
    }
}
