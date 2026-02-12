// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift Package Manager required to build this package.

import PackageDescription

let package = Package(
    name: "JumpOn2",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "JumpOn2",
            targets: ["JumpOn2"]
        ),
    ],
    targets: [
        .target(
            name: "JumpOn2",
            path: "JumpOn2/Sources",
            resources: [
                .copy("../Resources/UniverseData.json")
            ]
        ),
    ]
)
