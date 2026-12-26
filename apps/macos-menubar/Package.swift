// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "Minar",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "Minar", targets: ["Minar"]),
    ],
    targets: [
        .target(
            name: "MinarCore",
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),
        .executableTarget(
            name: "Minar",
            dependencies: ["MinarCore"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),
        .testTarget(
            name: "MinarTests",
            dependencies: ["MinarCore"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),
    ]
)
