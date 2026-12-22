// swift-tools-version: 6.2
import PackageDescription

#if os(Linux)
let excludedSources = [
  "LibraryModels.swift", "LibrarySection.swift", "LibraryStore.swift", "MacLibraryImporter.swift",
]
let excludedTests = [
  "LibrarySectionTests.swift", "MacLibraryImporterTests.swift", "SnippetSearchTests.swift",
]
#else
let excludedSources: [String] = []
let excludedTests: [String] = []
#endif

let swiftSettings: [SwiftSetting] = [
  .swiftLanguageMode(.v5),
  .defaultIsolation(MainActor.self),
]

let package = Package(
  name: "SnippetsLabKit",
  platforms: [.iOS(.v18), .macOS(.v15)],
  products: [
    .library(name: "SnippetsLabKit", targets: ["SnippetsLabKit"])
  ],
  targets: [
    .target(
      name: "SnippetsLabKit",
      exclude: excludedSources,
      swiftSettings: swiftSettings
    ),
    .testTarget(
      name: "SnippetsLabKitTests",
      dependencies: ["SnippetsLabKit"],
      exclude: excludedTests,
      resources: [.copy("Fixtures")],
      swiftSettings: swiftSettings
    ),
  ]
)
