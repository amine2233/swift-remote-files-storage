// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "remote-files-storage",
    platforms: [.iOS(.v16), .macOS(.v13), .tvOS(.v16), .watchOS(.v9), .visionOS(.v1)],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other
        // packages.
        .library(
            name: "RemoteFilesStorage",
            targets: ["RemoteFilesStorage"]
        ),
        .library(
            name: "RemoteFilesStorageAWSS3",
            targets: ["RemoteFilesStorageAWSS3"]
        ),
        .executable(name: "demo", targets: ["demo"])
    ],
    dependencies: [
        .package(
            url: "https://github.com/soto-project/soto",
            from: "7.13.0"
        ),
        .package(
            url: "https://github.com/apple/swift-argument-parser.git",
            from: "1.2.0"
        ),
        .package(
            url: "https://github.com/apple/swift-crypto",
            from: "3.12.0"
        ),
        .package(
            url: "https://github.com/tuist/Path",
            exact: "0.3.8"
        )
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .executableTarget(
            name: "demo",
            dependencies: [
                .target(name: "RemoteFilesStorage"),
                .target(name: "RemoteFilesStorageAWSS3"),
                .product(
                    name: "ArgumentParser",
                    package: "swift-argument-parser"
                )
            ]
        ),
        .target(
            name: "RemoteFilesStorage",
            dependencies: [
            ]
        ),
        .testTarget(
            name: "RemoteFilesStorageTests",
            dependencies: ["RemoteFilesStorage"]
        ),
        .testTarget(
            name: "RemoteFilesStorageAWSS3Tests",
            dependencies: [
                "RemoteFilesStorageAWSS3",
                "RemoteFilesStorage",
                .product(name: "SotoS3", package: "soto")
            ]
        ),
        .target(
            name: "RemoteFilesStorageAWSS3",
            dependencies: [
                .target(
                    name: "RemoteFilesStorage"
                ),
                .product(
                    name: "Path",
                    package: "Path"
                ),
                .product(
                    name: "Crypto",
                    package: "swift-crypto"
                ),
                .product(
                    name: "SotoS3",
                    package: "soto"
                )
            ]
        )
    ]
)
