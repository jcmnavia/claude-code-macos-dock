// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Dockling",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Dockling", targets: ["Dockling"]),
        .executable(name: "dockling-preview", targets: ["DocklingPreview"]),
        .executable(name: "dockling-hook", targets: ["DocklingHook"]),
        .library(name: "DocklingKit", targets: ["DocklingKit"]),
    ],
    targets: [
        // Pure logic + drawing. No AppKit: everything here renders into a CGContext,
        // so the same code drives the live app, the preview tool and the tests.
        .target(name: "DocklingKit"),
        // The macOS app: transparent stage window on top of the Dock.
        .executableTarget(name: "Dockling", dependencies: ["DocklingKit"]),
        // Passes Claude Code's hook events to the app.
        .executableTarget(name: "DocklingHook", dependencies: ["DocklingKit"]),
        // Renders contact sheets of each act to PNG for visual checks.
        .executableTarget(name: "DocklingPreview", dependencies: ["DocklingKit"]),
        .testTarget(name: "DocklingKitTests", dependencies: ["DocklingKit"]),
    ]
)
