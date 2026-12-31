// swift-tools-version: 6.0
import PackageDescription

/// Barq, Mustafa's app for moving files between phones, as a part of Merula. `Vendor` is Barq's own code, written by scripts/sync_barq.sh
/// and never edited here. `Host` is the bridge to Merula. In a module of its own Barq keeps its names and its Swift 5 language mode.
let package = Package(
    name: "BarqKit",
    platforms: [.iOS(.v18)],
    products: [.library(name: "BarqKit", targets: ["BarqKit"])],
    targets: [
        .target(name: "BarqKit", exclude: ["Vendor/VENDORED.md"], resources: [.copy("Vendor/Resources/index.html")]),
    ],
    swiftLanguageModes: [.v5]
)
