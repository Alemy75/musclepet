// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MusclePetCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "MusclePetCore", targets: ["MusclePetCore"])],
    targets: [
        .target(name: "MusclePetCore"),
        .testTarget(name: "MusclePetCoreTests", dependencies: ["MusclePetCore"]),
    ]
)
