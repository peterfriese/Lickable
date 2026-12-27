// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LickableCLI",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "lickable", targets: ["LickableCLI"]),
        .library(name: "LickableCore", targets: ["LickableCore"]),
        .library(name: "LickableDiscovery", targets: ["LickableDiscovery"]),
        .library(name: "LickableRules", targets: ["LickableRules"]),
        .library(name: "LickableMedia", targets: ["LickableMedia"]),
        .library(name: "LickableEval", targets: ["LickableEval"]),
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "600.0.0"),
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.5.0"),
    ],
    targets: [
        .target(
            name: "LickableCore",
            dependencies: []
        ),
        .target(
            name: "LickableDiscovery",
            dependencies: [
                "LickableCore"
            ]
        ),
        .target(
            name: "LickableRules",
            dependencies: [
                "LickableCore",
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "LickableMedia",
            dependencies: [
                "LickableCore"
            ]
        ),
        .target(
            name: "LickableEval",
            dependencies: [
                "LickableCore",
                "LickableRules",
            ]
        ),
        .executableTarget(
            name: "LickableCLI",
            dependencies: [
                "LickableCore",
                "LickableDiscovery",
                "LickableRules",
                "LickableMedia",
                "LickableEval",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),
        .testTarget(
            name: "LickableCoreTests",
            dependencies: ["LickableCore"]
        ),
        .testTarget(
            name: "LickableDiscoveryTests",
            dependencies: ["LickableDiscovery", "LickableCore"]
        ),
        .testTarget(
            name: "LickableRulesTests",
            dependencies: ["LickableRules", "LickableCore"]
        ),
        .testTarget(
            name: "LickableMediaTests",
            dependencies: ["LickableMedia", "LickableCore"]
        ),
        .testTarget(
            name: "LickableEvalTests",
            dependencies: ["LickableEval", "LickableRules", "LickableCore"]
        ),
    ]
)
