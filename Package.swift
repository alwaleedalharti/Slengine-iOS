// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "DraftKit", platforms: [.iOS(.v17), .macOS(.v13)],
  products: [
    .executable(name: "DraftReplay", targets: ["DraftReplay"]),
    .library(name: "DraftKit", targets: ["DraftKit"]),
  ],
  targets: [
    .executableTarget(name: "DraftReplay", dependencies: ["DraftKit"]),
    .target(name: "DraftKit"), .testTarget(name: "DraftKitTests", dependencies: ["DraftKit"]),
  ])
