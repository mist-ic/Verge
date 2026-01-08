// swift-tools-version: 5.9
// Verge — Vision Pro prototype.
// Built against visionOS 1.0 SDK; will track newer visionOS releases as they ship.

import PackageDescription

let package = Package(
    name: "VergeVisionPrototype",
    platforms: [
        .visionOS(.v1),
    ],
    products: [
        .executable(name: "VergeVisionPrototype", targets: ["VergeVisionPrototype"]),
        .library(name: "VergeVision", targets: ["VergeVision"]),
    ],
    targets: [
        .target(
            name: "VergeVision",
            path: "Sources/VergeVision"
        ),
        .executableTarget(
            name: "VergeVisionPrototype",
            dependencies: ["VergeVision"],
            path: "Sources/VergeVisionPrototype"
        ),
    ]
)
