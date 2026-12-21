// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "consumer",
    platforms: [.macOS(.v27)],
    dependencies: [
        .package(url: "https://github.com/rule-codes/sql", branch: "main"),
        .package(url: "https://github.com/rule-codes/rule", branch: "main"),
    ],
    targets: [
        .target(
            name: "Consumer",
            dependencies: [
                .product(name: "SQL", package: "sql"),
                .product(name: "Rule", package: "rule"),
            ]
        ),
        .testTarget(name: "Consumer Tests", dependencies: ["Consumer"]),
    ]
)
