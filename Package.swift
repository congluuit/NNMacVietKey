// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "NanoMacVietKey",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "NanoMacVietKey", targets: ["NanoMacVietKey"])],
    targets: [
        .target(name: "VietnameseCore"),
        .target(name: "NanoCore"),
        .executableTarget(name: "NanoMacVietKey", dependencies: ["VietnameseCore", "NanoCore"]),
        .testTarget(name: "NanoMacVietKeyTests", dependencies: ["NanoMacVietKey", "VietnameseCore", "NanoCore"]),
    ]
)
