// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "VoiceBriefInsertionSpike",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "VoiceBriefInsertionSpike",
            targets: ["VoiceBriefInsertionSpike"]
        )
    ],
    targets: [
        .executableTarget(
            name: "VoiceBriefInsertionSpike"
        )
    ]
)
