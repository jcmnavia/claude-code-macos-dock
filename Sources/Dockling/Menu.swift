import AppKit
import DocklingKit
import ServiceManagement

/// The menu bar icon, and the same menu on a right-click.
@MainActor final class Menu: NSObject, NSMenuDelegate {
    private let settings: Settings
    private let stage: Stage
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()

    init(settings: Settings, stage: Stage) {
        self.settings = settings
        self.stage = stage
        super.init()
        menu.delegate = self
        menu.autoenablesItems = false
        item.menu = menu
        stage.showMenu = { [weak self] event in
            guard let self, let view = event.window?.contentView else { return }
            NSMenu.popUpContextMenu(menu, with: event, for: view)
        }
        refreshIcon()
    }

    private func refreshIcon() {
        item.button?.image = Self.portrait(settings.mascot, custom: currentCustom, side: 20)
        item.button?.toolTip = "Dockling"
    }

    private var currentCustom: CustomMascot? {
        settings.custom.flatMap { name in CustomMascot.all(in: Settings.mascotsFolder).first { $0.name == name } }
    }

    static func portrait(_ mascot: Mascot, custom: CustomMascot? = nil, side: CGFloat) -> NSImage? {
        var scene = Scene(.stand, t: 0.1, mascot: mascot)
        scene.custom = custom
        guard let bounds = scene.render().inkBounds, let image = scene.render().makeImage(),
              let cropped = image.cropping(to: CGRect(
                x: bounds.minX + PixelCanvas.originX, y: PixelCanvas.maxY - bounds.maxY,
                width: bounds.maxX - bounds.minX + 1, height: bounds.maxY - bounds.minY + 1)) else { return nil }
        let scale = side / CGFloat(max(cropped.width, cropped.height))
        let size = NSSize(width: CGFloat(cropped.width) * scale, height: CGFloat(cropped.height) * scale)
        return NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSGraphicsContext.current?.imageInterpolation = .none
            NSGraphicsContext.current?.cgContext.draw(cropped, in: CGRect(x: (rect.width - size.width) / 2, y: 0, width: size.width, height: size.height))
            return true
        }
    }

    // MARK: Building

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        add("Mascot", to: menu, submenu: mascots())
        add("Do", to: menu, submenu: acts())
        add("Size", to: menu, submenu: sizes())
        menu.addItem(.separator())
        add("Pause", to: menu, #selector(togglePause), on: stage.isPaused)
        add("Act Out Claude Code", to: menu, #selector(toggleClaude), on: settings.followsClaude)
        add("Show in Full Screen", to: menu, #selector(toggleFullScreen), on: settings.showsInFullScreen)
        add("Connect to Claude Code…", to: menu, #selector(connect))
        menu.addItem(.separator())
        if !AXIsProcessTrusted() { add("Find the Dock Exactly…", to: menu, #selector(askForAccessibility)) }
        if Bundle.main.bundleIdentifier != nil {
            add("Open at Login", to: menu, #selector(toggleLogin), on: SMAppService.mainApp.status == .enabled)
        }
        add("Credits and Licences", to: menu, #selector(credits))
        menu.addItem(.separator())
        add("Quit Dockling", to: menu, #selector(quit))
    }

    @discardableResult
    private func add(_ title: String, to menu: NSMenu, _ action: Selector? = nil, on: Bool = false, value: Any? = nil, image: NSImage? = nil, submenu: NSMenu? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.state = on ? .on : .off
        item.representedObject = value
        item.image = image
        item.submenu = submenu
        menu.addItem(item)
        return item
    }

    private func mascots() -> NSMenu {
        let menu = NSMenu()
        for (title, cast) in [("Pixel Art", Mascot.detailed), ("8-Bit", Mascot.eightBit)] {
            menu.addItem(.sectionHeader(title: title))
            for mascot in cast {
                add(mascot.title, to: menu, #selector(pickMascot), on: settings.custom == nil && settings.mascot == mascot, value: mascot.rawValue, image: Self.portrait(mascot, side: 22))
            }
        }
        menu.addItem(.sectionHeader(title: "Yours"))
        for custom in CustomMascot.all(in: Settings.mascotsFolder) {
            add(custom.name, to: menu, #selector(pickCustom), on: settings.custom == custom.name, value: custom.name, image: Self.portrait(.tully, custom: custom, side: 22))
        }
        add("Add Your Own…", to: menu, #selector(openMascotsFolder))
        return menu
    }

    private func acts() -> NSMenu {
        let menu = NSMenu()
        add("Surprise Me", to: menu, #selector(pickAct), on: stage.chosen == nil)
        for group in Act.Group.allCases {
            menu.addItem(.sectionHeader(title: group.rawValue))
            for act in Act.pastimes where act.group == group {
                add(act.title, to: menu, #selector(pickAct), on: stage.chosen == act, value: act.rawValue)
            }
        }
        return menu
    }

    private func sizes() -> NSMenu {
        let menu = NSMenu()
        for size in Settings.sizes { add(size.title, to: menu, #selector(pickSize), on: settings.size == size.points, value: size.points) }
        return menu
    }

    // MARK: Actions

    @objc private func pickMascot(_ sender: NSMenuItem) {
        guard let name = sender.representedObject as? String, let mascot = Mascot(rawValue: name) else { return }
        settings.mascot = mascot
        settings.custom = nil
        stage.reloadMascot()
        refreshIcon()
    }

    @objc private func pickCustom(_ sender: NSMenuItem) {
        settings.custom = sender.representedObject as? String
        stage.reloadMascot()
        refreshIcon()
    }

    @objc private func pickAct(_ sender: NSMenuItem) { stage.choose((sender.representedObject as? String).flatMap(Act.init)) }

    @objc private func pickSize(_ sender: NSMenuItem) {
        guard let points = sender.representedObject as? Double else { return }
        settings.size = points
        stage.resize()
    }

    @objc private func togglePause() { stage.isPaused.toggle() }
    @objc private func toggleClaude() { settings.followsClaude.toggle() }
    @objc private func toggleFullScreen() { settings.showsInFullScreen.toggle(); stage.resize() }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() }
        } catch { tell("Could not change Open at Login", error.localizedDescription) }
    }

    @objc private func askForAccessibility() {
        // The option's name as a string: the imported constant is not safe to read under strict concurrency.
        AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    @objc private func openMascotsFolder() {
        let folder = Settings.mascotsFolder
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let guide = folder.appendingPathComponent("How to add a mascot.txt")
        if !FileManager.default.fileExists(atPath: guide.path) {
            try? """
            Save a PNG with a transparent background in this folder. Its file name becomes the mascot's name.

            - Up to 40 x 40 pixels. Around 22 wide and 22 to 32 tall fits the props best.
            - Draw the body without arms, facing you, standing on the bottom edge. Dockling adds the arms.
            - Eyes work best about 11 pixels above the bottom.
            - Optional: add "<name>-blink.png", the same picture with closed eyes.

            Only add artwork you made or have the right to use.
            """.write(to: guide, atomically: true, encoding: .utf8)
        }
        NSWorkspace.shared.open(folder)
    }

    @objc private func connect() {
        guard let plugin = Bundle.main.resourceURL?.appendingPathComponent("claude-plugin"), FileManager.default.fileExists(atPath: plugin.path) else {
            tell("Not available here", "Build the app with Scripts/build-app.sh and open it from there.")
            return
        }
        let commands = "claude plugin marketplace add \"\(plugin.path)\"\nclaude plugin install dockling@dockling"
        let alert = NSAlert()
        alert.messageText = "Connect to Claude Code"
        alert.informativeText = """
        Run these two commands in a terminal, then restart Claude Code:

        \(commands)

        Dockling then learns what kind of thing Claude is doing, such as running a command or waiting for you. It never sees what you or Claude write.
        """
        alert.addButton(withTitle: "Copy Commands")
        alert.addButton(withTitle: "Close")
        NSApp.activate()
        if alert.runModal() == .alertFirstButtonReturn {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(commands, forType: .string)
        }
    }

    @objc private func credits() {
        if let notice = Bundle.main.url(forResource: "NOTICE", withExtension: "md"), let text = try? String(contentsOf: notice, encoding: .utf8) {
            tell("Credits and Licences", text.replacingOccurrences(of: "# Notices\n\n", with: "").replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "`", with: ""))
        } else { tell("Credits and Licences", "See LICENSE and NOTICE.md in the project.") }
    }

    private func tell(_ title: String, _ text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        NSApp.activate()
        alert.runModal()
    }
}
