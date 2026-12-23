// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CastleWaitsCore",
    platforms: [
        .macOS(.v13),
        .iOS(.v17)
    ],
    products: [
        .library(name: "CastleWaitsCore", targets: ["CastleWaitsCore"])
    ],
    targets: [
        .target(
            name: "CastleWaitsCore",
            path: "CastleWaits/Core"
        ),
        .testTarget(
            name: "CastleWaitsCoreTests",
            dependencies: ["CastleWaitsCore"],
            path: "CastleWaitsTests",
            resources: [
                .copy("Fixtures")
            ]
        )
    ]
)
