// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KeyboardHelper",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "KeyboardCore",
            targets: ["KeyboardCore"]
        ),
        .library(
            name: "KeyboardHardware",
            targets: ["KeyboardHardware"]
        ),
        .library(
            name: "KeyboardHelperUI",
            targets: ["KeyboardHelperUI"]
        ),
        .executable(
            name: "KeyboardHelper",
            targets: ["KeyboardHelperApp"]
        )
    ],
    targets: [
        .target(
            name: "KeyboardCore"
        ),
        .target(
            name: "KeyboardHardware",
            dependencies: ["KeyboardCore"]
        ),
        .target(
            name: "KeyboardHelperUI",
            dependencies: ["KeyboardCore", "KeyboardHardware"]
        ),
        .executableTarget(
            name: "KeyboardHelperApp",
            dependencies: ["KeyboardHelperUI"]
        ),
        .testTarget(
            name: "KeyboardCoreTests",
            dependencies: ["KeyboardCore"]
        ),
        .testTarget(
            name: "KeyboardHardwareTests",
            dependencies: ["KeyboardHardware", "KeyboardCore"]
        ),
        .testTarget(
            name: "KeyboardHelperIntegrationTests",
            dependencies: ["KeyboardHelperUI", "KeyboardCore", "KeyboardHardware"]
        )
    ]
)
