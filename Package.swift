// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "Mackeys",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Mackeys", targets: ["Mackeys"]),
        .library(name: "MackeysCore", targets: ["MackeysCore"])
    ],
    targets: [
        .target(name: "MackeysCore"),
        .executableTarget(
            name: "Mackeys",
            dependencies: ["MackeysCore"]
        ),
        .testTarget(
            name: "MackeysCoreTests",
            dependencies: ["MackeysCore"]
        )
    ]
)
