import DocklingKit
import Foundation

/// What the user picked in the menu.
@MainActor final class Settings {
    static let sizes: [(title: String, points: Double)] = [("Small", 1.5), ("Medium", 2), ("Large", 3)]

    private let store = UserDefaults.standard

    private func write(_ value: Any?, _ key: String) { store.set(value, forKey: key) }

    var mascot: Mascot {
        get { store.string(forKey: "mascot").flatMap(Mascot.init) ?? .tully }
        set { write(newValue.rawValue, "mascot") }
    }
    /// The name of a picture in the Mascots folder, when one of those is on stage.
    var custom: String? {
        get { store.string(forKey: "custom") }
        set { write(newValue, "custom") }
    }
    /// Points per cell.
    var size: Double {
        get { let saved = store.double(forKey: "size"); return Self.sizes.contains { $0.points == saved } ? saved : 2 }
        set { write(newValue, "size") }
    }
    var followsClaude: Bool {
        get { store.object(forKey: "followsClaude") as? Bool ?? true }
        set { write(newValue, "followsClaude") }
    }
    /// Off by default: over a full-screen app there is no Dock to stand on.
    var showsInFullScreen: Bool {
        get { store.bool(forKey: "showsInFullScreen") }
        set { write(newValue, "showsInFullScreen") }
    }

    static var mascotsFolder: URL { HookSocket.folder.appendingPathComponent("Mascots", isDirectory: true) }
}
