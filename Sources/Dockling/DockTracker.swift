import AppKit
import ApplicationServices
import DocklingKit

/// Finds the Dock. Exact with Accessibility access, a close estimate without it.
@MainActor enum DockTracker {
    struct Spot {
        var screen: NSScreen
        var ground: Ground
        /// True while a full-screen app has put the Dock away.
        var isFullScreen: Bool
    }

    /// The screen the Dock is on, and where to stand on it.
    static func locate(margin: CGFloat) -> Spot? {
        guard let primary = NSScreen.screens.first else { return nil }
        // In full screen macOS still reports room for the Dock, but the Dock's own window is off screen.
        guard let window = dockWindow() else {
            let screen = NSScreen.main ?? primary
            let away = DockMetrics(edge: .bottom, bar: .zero, isHidden: true, source: .estimate)
            return Spot(screen: screen, ground: Ground.make(dock: away, screenFrame: screen.frame, visibleFrame: screen.visibleFrame, margin: margin), isFullScreen: true)
        }
        let middle = CGPoint(x: window.midX, y: primary.frame.height - window.midY)
        let shown = NSScreen.screens.first { $0.frame.contains(middle) }
        if AXIsProcessTrusted(), let list = accessibilityFrame() {
            let middle = CGPoint(x: list.midX, y: primary.frame.height - list.midY)
            let screen = NSScreen.screens.first { $0.frame.insetBy(dx: -2, dy: -2).contains(middle) } ?? dockScreen ?? primary
            let dock = DockLayout.fromAccessibility(
                listOrigin: list.origin, listSize: list.size, primaryScreenHeight: primary.frame.height, screenFrame: screen.frame)
            return Spot(screen: screen, ground: Ground.make(dock: dock, screenFrame: screen.frame, visibleFrame: screen.visibleFrame, margin: margin), isFullScreen: false)
        }
        let screen = shown ?? dockScreen ?? primary
        return Spot(screen: screen, ground: Ground.make(dock: estimate(screen), screenFrame: screen.frame, visibleFrame: screen.visibleFrame, margin: margin), isFullScreen: false)
    }

    /// The Dock's window, which covers its whole screen, or nil when it is not showing. Needs no permission.
    private static func dockWindow() -> CGRect? {
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else { return nil }
        let level = Int(CGWindowLevelForKey(.dockWindow))
        return windows.first {
            $0[kCGWindowOwnerPID as String] as? pid_t == dock.processIdentifier && $0[kCGWindowLayer as String] as? Int == level
        }.flatMap { $0[kCGWindowBounds as String] as? NSDictionary }.flatMap { CGRect(dictionaryRepresentation: $0) }
    }

    /// Compares the estimated bar with the exact one, for checking the estimate on a new version of macOS.
    static func report() -> String {
        guard let screen = dockScreen ?? NSScreen.screens.first else { return "no screen" }
        let bar = estimate(screen).bar
        let exact = accessibilityFrame().map { "x \($0.minX) width \($0.width) height \($0.height)" } ?? "not available"
        return "estimate: x \(bar.minX) width \(bar.width) height \(bar.height)\nexact:    \(exact)\nshowing:  \(dockWindow() != nil)"
    }

    private static var dockScreen: NSScreen? {
        NSScreen.screens.first { $0.visibleFrame.minY - $0.frame.minY > 8 }
    }

    private static func accessibilityFrame() -> CGRect? {
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else { return nil }
        let app = AXUIElementCreateApplication(dock.processIdentifier)
        AXUIElementSetMessagingTimeout(app, 0.25)
        func value(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
            var out: CFTypeRef?
            return AXUIElementCopyAttributeValue(element, name as CFString, &out) == .success ? out : nil
        }
        guard let children = value(app, kAXChildrenAttribute) as? [AXUIElement],
              let list = children.first(where: { value($0, kAXRoleAttribute) as? String == kAXListRole }),
              let position = value(list, kAXPositionAttribute), CFGetTypeID(position) == AXValueGetTypeID(),
              let size = value(list, kAXSizeAttribute), CFGetTypeID(size) == AXValueGetTypeID() else { return nil }
        var origin = CGPoint.zero, extent = CGSize.zero
        guard AXValueGetValue(position as! AXValue, .cgPoint, &origin), AXValueGetValue(size as! AXValue, .cgSize, &extent),
              extent.width > 1, extent.height > 1 else { return nil }
        return CGRect(origin: origin, size: extent)
    }

    private static func estimate(_ screen: NSScreen) -> DockMetrics {
        let settings = UserDefaults(suiteName: "com.apple.dock")
        func identifiers(_ key: String) -> [String] {
            (settings?.array(forKey: key) ?? []).enumerated().map { index, item in
                ((item as? [String: Any])?["tile-data"] as? [String: Any])?["bundle-identifier"] as? String ?? "\(key).\(index)"
            }
        }
        let running = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }.compactMap(\.bundleIdentifier)
        let count = DockLayout.itemCount(
            persistentApps: identifiers("persistent-apps"), runningApps: running,
            persistentOthers: settings?.array(forKey: "persistent-others")?.count ?? 0,
            recentApps: identifiers("recent-apps"), showRecents: settings?.object(forKey: "show-recents") as? Bool ?? true)
        return DockLayout.estimate(
            screenFrame: screen.frame, visibleFrame: screen.visibleFrame,
            tileSize: settings?.object(forKey: "tilesize") as? CGFloat ?? 48, itemCount: count.items, separatorCount: count.separators)
    }
}
