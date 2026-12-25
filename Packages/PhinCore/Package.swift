// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "PhinCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "PhinCore", targets: ["PhinCore"]),
    ],
    targets: [
        .target(name: "PhinCore"),
        .testTarget(name: "PhinCoreTests", dependencies: ["PhinCore"]),
    ]
)
