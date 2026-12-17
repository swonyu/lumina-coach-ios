// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Lumina",
    platforms: [.iOS(.v17), .macOS(.v14)],
    targets: [
        .target(name: "Lumina", path: "Core"),
        .testTarget(name: "LuminaTests", dependencies: ["Lumina"], path: "Tests")
    ],
    swiftLanguageModes: [.v5]
)
