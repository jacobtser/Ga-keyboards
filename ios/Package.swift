// swift-tools-version:5.7
// Lets `swift test` exercise the shared Ga character table and the keyboard
// layout without Xcode or a simulator. The app itself is built from
// project.yml (XcodeGen).
import PackageDescription

let package = Package(
    name: "GaKeyboardShared",
    platforms: [.iOS(.v15), .macOS(.v12)],
    targets: [
        .target(name: "GaCharacters", path: "Shared", sources: ["GaCharacters.swift", "GaText.swift"]),
        .target(name: "GaLayout", path: "GaKeyboardExtension", sources: ["KeyboardLayout.swift"]),
        .testTarget(name: "GaCharactersTests", dependencies: ["GaCharacters", "GaLayout"], path: "Tests/GaCharactersTests"),
    ]
)
