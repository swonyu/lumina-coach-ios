// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LuminaPrototype",
    platforms: [.iOS(.v17), .macOS(.v14)],
    targets: [
        .target(name: "LuminaPrototype", path: "Core"),
        .testTarget(name: "LuminaPrototypeTests", dependencies: ["LuminaPrototype"], path: "Tests")
    ]
)
