// swift-tools-version: 6.0
import PackageDescription

/// Pure logic with no UI and no playback framework: everything here can be tested in milliseconds.
let package = Package(
    name: "SahraCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "SahraCore", targets: ["SahraCore"])],
    targets: [
        .target(name: "SahraCore"),
        .testTarget(name: "SahraCoreTests", dependencies: ["SahraCore"]),
    ],
    swiftLanguageModes: [.v6]
)
