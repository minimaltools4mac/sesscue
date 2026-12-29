// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SessCue",
    platforms: [.macOS("15.0")],
    targets: [
        .target(name: "TafelKit"),
        .executableTarget(name: "SessCue", dependencies: ["TafelKit"]),
        .testTarget(name: "TafelKitTests", dependencies: ["TafelKit"]),
    ],
    swiftLanguageModes: [.v5]
)
