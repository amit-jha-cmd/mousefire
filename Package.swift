// swift-tools-version: 6.0
import PackageDescription

// MouseFire — keyboard-driven mouse replacement for macOS.
//
// The package is split into two targets so the interaction logic can be unit-tested
// without any system permissions or UI:
//   • MouseFireKit  — pure, Sendable value types (geometry, coordinate spaces,
//                     key maps, the selection state machine). No AppKit, no I/O.
//   • MouseFire     — the AppKit/SwiftUI agent app that wires the kit to the system
//                     (overlay panel, event tap, synthetic clicks, permissions).
//
// Swift tools 6.0 turns on complete strict-concurrency checking by default, which we
// rely on to keep the C event-tap callback boundary memory- and data-race-safe.
let package = Package(
    name: "MouseFire",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "MouseFire", targets: ["MouseFire"])
    ],
    targets: [
        .target(name: "MouseFireKit"),
        .executableTarget(
            name: "MouseFire",
            dependencies: ["MouseFireKit"]
        ),
        .testTarget(
            name: "MouseFireKitTests",
            dependencies: ["MouseFireKit"]
        ),
    ]
)
