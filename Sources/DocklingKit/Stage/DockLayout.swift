import CoreGraphics

public enum DockEdge: Sendable {
    case bottom, left, right
}

/// Where the Dock's bar is, in screen coordinates (origin bottom-left, y up).
public struct DockMetrics: Sendable, Equatable {
    public enum Source: Sendable {
        /// Read from the Dock through Accessibility. Exact.
        case accessibility
        /// Worked out from the screen's frames and the Dock's settings. Close, but the item count can be off.
        case estimate
    }

    public var edge: DockEdge
    public var bar: CGRect
    /// True when the Dock is off screen: auto-hidden, or a full-screen app is in front.
    public var isHidden: Bool
    public var source: Source

    public init(edge: DockEdge, bar: CGRect, isHidden: Bool, source: Source) {
        self.edge = edge
        self.bar = bar
        self.isHidden = isHidden
        self.source = source
    }
}

public enum DockLayout {
    // Measured on macOS 27 with a 40 pt tile size: each item is two points wider than a tile, a separator
    // is 0.45 of an item, the bar is 14 points taller than a tile, and it has 2.55 points of padding per end.
    static let itemPadding: CGFloat = 2
    static let separatorRatio: CGFloat = 0.45
    static let barPadding: CGFloat = 14
    static let endPadding: CGFloat = 5.1
    /// The visible frame stops one point above the bar.
    static let gapAboveBar: CGFloat = 1
    /// Insets smaller than this are not a Dock (an auto-hidden Dock leaves a few points at most).
    static let minimumInset: CGFloat = 8

    /// Works out the Dock's bar without Accessibility, from how far the visible frame is inset.
    public static func estimate(
        screenFrame: CGRect, visibleFrame: CGRect, tileSize: CGFloat, itemCount: Int, separatorCount: Int
    ) -> DockMetrics {
        let itemWidth = tileSize + itemPadding
        let wanted = CGFloat(itemCount) * itemWidth + CGFloat(separatorCount) * itemWidth * separatorRatio + endPadding
        let thickness = tileSize + barPadding

        let leftInset = visibleFrame.minX - screenFrame.minX
        let rightInset = screenFrame.maxX - visibleFrame.maxX
        let bottomInset = visibleFrame.minY - screenFrame.minY

        if leftInset > minimumInset || rightInset > minimumInset {
            let length = min(wanted, visibleFrame.height)
            let onLeft = leftInset > rightInset
            let x = onLeft
                ? visibleFrame.minX - gapAboveBar - thickness
                : visibleFrame.maxX + gapAboveBar
            let bar = CGRect(x: x, y: visibleFrame.midY - length / 2, width: thickness, height: length)
            return DockMetrics(edge: onLeft ? .left : .right, bar: bar, isHidden: false, source: .estimate)
        }

        let length = min(wanted, screenFrame.width)
        let x = screenFrame.midX - length / 2
        guard bottomInset > minimumInset else {
            let offscreen = CGRect(x: x, y: screenFrame.minY - thickness, width: length, height: thickness)
            return DockMetrics(edge: .bottom, bar: offscreen, isHidden: true, source: .estimate)
        }
        let top = visibleFrame.minY - gapAboveBar
        let bar = CGRect(x: x, y: top - thickness, width: length, height: thickness)
        return DockMetrics(edge: .bottom, bar: bar, isHidden: false, source: .estimate)
    }

    /// Converts the frame Accessibility reports for the Dock's list. Accessibility uses a top-left origin
    /// measured from the primary screen, with y growing downward.
    public static func fromAccessibility(
        listOrigin: CGPoint, listSize: CGSize, primaryScreenHeight: CGFloat, screenFrame: CGRect
    ) -> DockMetrics {
        let bar = CGRect(
            x: listOrigin.x, y: primaryScreenHeight - listOrigin.y - listSize.height,
            width: listSize.width, height: listSize.height)
        let tolerance: CGFloat = 2

        if listSize.height > listSize.width {
            let onLeft = bar.midX < screenFrame.midX
            let hidden = onLeft ? bar.maxX <= screenFrame.minX + tolerance : bar.minX >= screenFrame.maxX - tolerance
            return DockMetrics(edge: onLeft ? .left : .right, bar: bar, isHidden: hidden, source: .accessibility)
        }
        let hidden = bar.maxY <= screenFrame.minY + tolerance
        return DockMetrics(edge: .bottom, bar: bar, isHidden: hidden, source: .accessibility)
    }

    /// Counts the tiles and separators the Dock should be showing, from its settings and the running apps.
    /// Apps are identified by bundle identifier.
    public static func itemCount(
        persistentApps: [String], runningApps: [String], persistentOthers: Int, recentApps: [String], showRecents: Bool
    ) -> (items: Int, separators: Int) {
        var apps: Set<String> = ["com.apple.finder"]
        apps.formUnion(persistentApps)
        apps.formUnion(runningApps)

        var recents: [String] = []
        if showRecents {
            for app in recentApps where !apps.contains(app) && !recents.contains(app) {
                recents.append(app)
            }
            recents = Array(recents.prefix(3))
        }

        let trash = 1
        return (
            items: apps.count + recents.count + persistentOthers + trash,
            separators: 1 + (recents.isEmpty ? 0 : 1)
        )
    }
}

/// The surface the mascot walks on, in screen coordinates.
public struct Ground: Sendable, Equatable {
    /// Height of the surface.
    public var y: CGFloat
    /// How far along it the mascot may go.
    public var xRange: ClosedRange<CGFloat>
    /// False when there is no Dock to stand on and the mascot is on the bottom edge of the screen instead.
    public var isOnDock: Bool

    public init(y: CGFloat, xRange: ClosedRange<CGFloat>, isOnDock: Bool) {
        self.y = y
        self.xRange = xRange
        self.isOnDock = isOnDock
    }

    /// `margin` keeps the mascot's body from hanging over the ends.
    public static func make(dock: DockMetrics, screenFrame: CGRect, visibleFrame: CGRect, margin: CGFloat) -> Ground {
        guard dock.edge == .bottom, !dock.isHidden else {
            let lo = visibleFrame.minX + margin, hi = visibleFrame.maxX - margin
            let range = lo <= hi ? lo...hi : visibleFrame.midX...visibleFrame.midX
            return Ground(y: screenFrame.minY, xRange: range, isOnDock: false)
        }
        // An estimated bar can be one tile off, so stay about half a tile further in.
        let safety = dock.source == .estimate ? dock.bar.height * 0.4 : 0
        let lo = dock.bar.minX + margin + safety, hi = dock.bar.maxX - margin - safety
        let range = lo <= hi ? lo...hi : dock.bar.midX...dock.bar.midX
        return Ground(y: dock.bar.maxY, xRange: range, isOnDock: true)
    }
}
