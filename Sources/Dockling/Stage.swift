import AppKit
import DocklingKit

/// The see-through window above the Dock and everything that happens in it.
@MainActor final class Stage: NSObject {
    private let settings: Settings
    private let panel: NSPanel
    private let view = StageView()
    private let sprite = CALayer()
    private var director: Director
    private var mind = ClaudeMind()
    private var custom: CustomMascot?
    private var picture = PixelCanvas()
    private var ground: Ground?
    private var timer: Timer?
    private var last = CACurrentMediaTime()
    private var lastSearch = 0.0
    private var grab: CGPoint?
    private var isAsleep = false
    private var isOffstage = false

    var isPaused = false { didSet { restart() } }
    var showMenu: ((NSEvent) -> Void)?

    private var cell: CGFloat { settings.size }

    init(settings: Settings) {
        self.settings = settings
        director = Director(range: 0...100, seed: UInt64.random(in: 0...UInt64.max))
        panel = StagePanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        super.init()

        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        // Just in front of the Dock, so feet overlap its edge.
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        panel.contentView = view
        view.wantsLayer = true
        view.layer?.addSublayer(sprite)
        view.stage = self
        sprite.magnificationFilter = .nearest
        sprite.minificationFilter = .nearest

        reloadMascot()
        findDock()
        director.carryToMiddle()
        if !isOffstage { panel.orderFrontRegardless() }

        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(sleep), name: NSWorkspace.screensDidSleepNotification, object: nil)
        workspace.addObserver(self, selector: #selector(wake), name: NSWorkspace.screensDidWakeNotification, object: nil)
        workspace.addObserver(self, selector: #selector(spaceChanged), name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        restart()
    }

    // MARK: Requests

    var chosen: Act? { director.chosen }
    var isBusyWithClaude: Bool { settings.followsClaude && mind.act != nil }

    func choose(_ act: Act?) { isPaused = false; director.choose(act) }

    func receive(_ events: [HookEvent]) {
        for event in events { mind.receive(event, now: CACurrentMediaTime()) }
    }

    func reloadMascot() {
        custom = settings.custom.flatMap { name in CustomMascot.all(in: Settings.mascotsFolder).first { $0.name == name } }
        if !isPaused { director.poke() }
        draw()
    }

    func resize() { findDock(); draw() }

    // MARK: Time

    private func restart() {
        timer?.invalidate()
        timer = nil
        guard !isPaused, !isAsleep else { return }
        last = CACurrentMediaTime()
        let timer = Timer(timeInterval: 1.0 / 24, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        timer.tolerance = 0.008
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    @objc private func sleep() { isAsleep = true; restart() }
    @objc private func wake() { isAsleep = false; restart() }
    @objc private func screensChanged() { findDock() }
    @objc private func spaceChanged() {
        findDock()
        // The Dock slides back a moment after the switch.
        perform(#selector(screensChanged), with: nil, afterDelay: 0.5)
    }

    @objc private func tick() {
        let now = CACurrentMediaTime()
        let dt = min(now - last, 0.25)
        last = now
        if now - lastSearch > 1.5 { findDock() }
        mind.tidy(now: now)
        if isOffstage { return }
        director.staysPut = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let helpers = settings.followsClaude ? mind.helpers(now: now) : []
        director.advance(dt, wanted: settings.followsClaude ? mind.act : nil, helpers: helpers.count)
        draw(helpers: helpers)
        // Let clicks through unless the pointer is right on the mascot.
        let through = grab == nil && !isOnMascot(NSEvent.mouseLocation)
        if panel.ignoresMouseEvents != through { panel.ignoresMouseEvents = through }
    }

    private func draw(helpers: [Helper] = []) {
        var scene = Scene(director.act, t: director.t, mascot: settings.mascot, facing: director.facing, extra: director.extra, helpers: helpers)
        scene.custom = custom
        let new = scene.render()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if new != picture || sprite.contents == nil {
            picture = new
            sprite.contents = new.makeImage()
        }
        let frame = CGRect(
            x: (director.x.rounded() - CGFloat(PixelCanvas.originX)) * cell, y: director.altitude.rounded() * cell,
            width: CGFloat(PixelCanvas.width) * cell, height: CGFloat(PixelCanvas.height) * cell)
        if sprite.frame != frame { sprite.frame = frame }
        CATransaction.commit()
    }

    // MARK: Place

    private func findDock() {
        lastSearch = CACurrentMediaTime()
        guard let spot = DockTracker.locate(margin: 13 * cell) else { return }
        let offstage = spot.isFullScreen && !settings.showsInFullScreen
        if offstage != isOffstage {
            isOffstage = offstage
            if offstage { panel.orderOut(nil) } else { panel.orderFrontRegardless() }
        }
        // Keep the old place while away, so the mascot is where it was when the Dock returns.
        if offstage && self.ground != nil { return }
        let screen = spot.screen, ground = spot.ground
        self.ground = ground
        let height = CGFloat(PixelCanvas.height + 60) * cell
        let frame = CGRect(x: screen.frame.minX, y: ground.y - CGFloat(PixelCanvas.originY) * cell, width: screen.frame.width, height: height)
        if panel.frame != frame { panel.setFrame(frame, display: true) }
        let range = (ground.xRange.lowerBound - frame.minX) / cell...(ground.xRange.upperBound - frame.minX) / cell
        if director.range != range { director.range = range }
    }

    /// A point on the screen as a cell of the current picture.
    private func cell(at point: CGPoint) -> Cell {
        let x = (point.x - panel.frame.minX - sprite.frame.minX) / cell, y = (point.y - panel.frame.minY - sprite.frame.minY) / cell
        return Cell(Int(x.rounded(.down)) - PixelCanvas.originX, Int(y.rounded(.down)) - PixelCanvas.originY)
    }

    private func isOnMascot(_ point: CGPoint) -> Bool {
        let c = cell(at: point)
        // Only the mascot itself can be grabbed, not a kite or a monitor off to the side. Below the ground is the Dock's.
        guard abs(c.x) < 16, c.y >= 0, c.y < 62 else { return false }
        return picture.at(c.x, c.y) != 0
    }

    // MARK: Mouse

    func mouseDown() { grab = NSEvent.mouseLocation }

    func mouseDragged() {
        guard let start = grab else { return }
        let point = NSEvent.mouseLocation
        if director.act != .carried {
            guard hypot(point.x - start.x, point.y - start.y) > 4 else { return }
            director.pickUp()
        }
        let x = (point.x - panel.frame.minX) / cell, y = (point.y - panel.frame.minY) / cell - CGFloat(PixelCanvas.originY) - 14
        director.carry(toX: clamp(x, 14, panel.frame.width / cell - 14), altitude: clamp(y, 0, 60))
    }

    func mouseUp() {
        if director.act == .carried { director.drop() } else { director.poke() }
        grab = nil
    }
}

private final class StagePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    // Allow the panel to reach below the usable area of the screen, where the Dock is.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

private final class StageView: NSView {
    weak var stage: Stage?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { stage?.mouseDown() }
    override func mouseDragged(with event: NSEvent) { stage?.mouseDragged() }
    override func mouseUp(with event: NSEvent) { stage?.mouseUp() }
    override func rightMouseDown(with event: NSEvent) { stage?.showMenu?(event) }
}
