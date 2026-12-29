// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SessCueConnector",
    platforms: [.macOS("15.0")],
    targets: [
        .target(name: "Naht"),
        .target(name: "Kabel", dependencies: ["Naht"]),
        .target(name: "Anschluss", dependencies: ["Naht"]),
        .executableTarget(name: "SessCueConnector", dependencies: ["Naht", "Kabel", "Anschluss"]),
        .testTarget(name: "NahtTests", dependencies: ["Naht"]),
        .testTarget(name: "KabelTests", dependencies: ["Kabel", "Naht"]),
        .testTarget(name: "AnschlussTests", dependencies: ["Anschluss", "Naht"]),
    ],
    swiftLanguageModes: [.v5]
)
