// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "AFKAlert",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "AFKAlertCore",
            targets: ["AFKAlertCore"]
        ),
        .executable(
            name: "AFKAlertApp",
            targets: ["AFKAlertApp"]
        ),
        .executable(
            name: "AFKAlertVerification",
            targets: ["AFKAlertVerification"]
        )
    ],
    targets: [
        .target(
            name: "AFKAlertCore"
        ),
        .executableTarget(
            name: "AFKAlertApp",
            dependencies: ["AFKAlertCore"]
        ),
        .executableTarget(
            name: "AFKAlertVerification",
            dependencies: ["AFKAlertCore"]
        )
    ]
)
