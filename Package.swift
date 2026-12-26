// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ha_hud",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "HAHudCore"),
        .executableTarget(name: "HAHud", dependencies: ["HAHudCore"]),
        .testTarget(name: "HAHudCoreTests", dependencies: ["HAHudCore"]),
    ]
)
