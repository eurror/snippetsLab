// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SnippetsLabKit",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "SnippetsLabKit", targets: ["SnippetsLabKit"])
    ],
    targets: [
        .target(
            name: "SnippetsLabKit",
            swiftSettings: [
                .swiftLanguageMode(.v5),
                .defaultIsolation(MainActor.self),
            ]
        ),
        .testTarget(
            name: "SnippetsLabKitTests",
            dependencies: ["SnippetsLabKit"],
            resources: [.copy("Fixtures")],
            swiftSettings: [
                .swiftLanguageMode(.v5),
                .defaultIsolation(MainActor.self),
            ]
        ),
    ]
)
