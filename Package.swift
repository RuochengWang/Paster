// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PasterCore",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "PasterCore", path: "Paster", exclude: ["UI", "Assets.xcassets", "PasterApp.swift", "Info.plist", "Paster.entitlements"], sources: ["Model", "Service"]),
        .testTarget(name: "PasterCoreTests", dependencies: ["PasterCore"], path: "Tests/PasterCoreTests")
    ]
)
