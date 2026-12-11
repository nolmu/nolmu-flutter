// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "nolmu",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "nolmu", targets: ["nolmu"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "nolmu",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [
                // privacy manifest: the SDK reads and writes one UserDefaults flag (reason CA92.1)
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
