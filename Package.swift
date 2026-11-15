// swift-tools-version:5.10
// © Computational Classnotes · CC BY-NC-SA 4.0
import PackageDescription

let package = Package(
    name: "ScreenRecorder",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(name: "ScreenRecorder", path: "Sources/ScreenRecorder")
    ]
)
