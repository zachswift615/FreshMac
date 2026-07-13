// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FreshMac",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "FreshMac",
            targets: ["App"]
        ),
        .library(
            name: "FreshMacCore",
            targets: ["Core", "Models"]
        )
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "App",
            dependencies: ["Core", "Models"],
            path: "App"
        ),
        .target(
            name: "Core",
            dependencies: ["Models"],
            path: "Core"
        ),
        .target(
            name: "Models",
            path: "Models"
        ),
        .testTarget(
            name: "FreshMacTests",
            dependencies: ["Core", "Models"]
        )
    ]
)
