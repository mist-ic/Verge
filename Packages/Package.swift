// swift-tools-version: 6.2
// Verge package graph.
// One local SPM package, several library products, dependencies flow strictly inward.
//
//   VergeCore        — pure types, no Apple framework imports
//        ▲
//        ├── SensingKit   — ARKit + LiDAR producer
//        ├── VisionKit    — FoundationModels narration producer
//        ├── HonestyKit   — fusion / abstention (depends on VergeCore only)
//        └── OutputKit    — PHASE + AVSpeechSynthesizer + CoreHaptics

import PackageDescription

let strictConcurrency: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableExperimentalFeature("DefaultIsolation=MainActor"),
]

let package = Package(
    name: "VergePackages",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "VergeCore", targets: ["VergeCore"]),
        .library(name: "SensingKit", targets: ["SensingKit"]),
        .library(name: "VisionKit", targets: ["VisionKit"]),
        .library(name: "HonestyKit", targets: ["HonestyKit"]),
        .library(name: "OutputKit", targets: ["OutputKit"]),
    ],
    targets: [
        .target(
            name: "VergeCore",
            path: "Sources/VergeCore",
            swiftSettings: strictConcurrency
        ),
        .target(
            name: "SensingKit",
            dependencies: ["VergeCore"],
            path: "Sources/SensingKit",
            swiftSettings: strictConcurrency
        ),
        .target(
            name: "VisionKit",
            dependencies: ["VergeCore"],
            path: "Sources/VisionKit",
            swiftSettings: strictConcurrency
        ),
        .target(
            name: "HonestyKit",
            dependencies: ["VergeCore"],
            path: "Sources/HonestyKit",
            swiftSettings: strictConcurrency
        ),
        .target(
            name: "OutputKit",
            dependencies: ["VergeCore"],
            path: "Sources/OutputKit",
            swiftSettings: strictConcurrency
        ),
        .testTarget(
            name: "HonestyKitTests",
            dependencies: ["HonestyKit", "VergeCore"],
            path: "Tests/HonestyKitTests",
            swiftSettings: strictConcurrency
        ),
        .testTarget(
            name: "VergeCoreTests",
            dependencies: ["VergeCore"],
            path: "Tests/VergeCoreTests",
            swiftSettings: strictConcurrency
        ),
    ]
)
