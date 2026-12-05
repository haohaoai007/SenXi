// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "SenXi",
    defaultLocalization: "zh-Hans",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "SenXiCore", targets: ["SenXiCore"]),
        .executable(name: "SenXi", targets: ["SenXi"])
    ],
    targets: [
        .target(
            name: "SenXiCore",
            path: "Sources/SenXiCore"
        ),
        .executableTarget(
            name: "SenXi",
            dependencies: ["SenXiCore"],
            path: "Sources/SenXi"
        ),
        .testTarget(
            name: "SenXiTests",
            dependencies: ["SenXiCore"],
            path: "Tests/SenXiTests"
        )
    ]
)
