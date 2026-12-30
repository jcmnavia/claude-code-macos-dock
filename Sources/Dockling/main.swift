import AppKit
import DocklingKit

@MainActor final class Delegate: NSObject, NSApplicationDelegate {
    private var stage: Stage?
    private var menu: Menu?
    private var mailbox: DispatchSourceRead?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let settings = Settings()
        let stage = Stage(settings: settings)
        self.stage = stage
        menu = Menu(settings: settings, stage: stage)

        if let handle = HookSocket.open() {
            let source = DispatchSource.makeReadSource(fileDescriptor: handle, queue: .main)
            source.setEventHandler { [weak stage] in
                MainActor.assumeIsolated { stage?.receive(HookSocket.drain(handle)) }
            }
            source.setCancelHandler { close(handle) }
            source.resume()
            mailbox = source
        }
    }
}

if CommandLine.arguments.contains("--where") { print(DockTracker.report()); exit(0) }

// Two mascots on one Dock would fight over the mailbox.
if let id = Bundle.main.bundleIdentifier, NSRunningApplication.runningApplications(withBundleIdentifier: id).count > 1 { exit(0) }

let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
