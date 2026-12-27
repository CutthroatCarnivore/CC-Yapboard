// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "YapKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "YapCore", targets: ["YapCore"]),
        .library(name: "YapSpeech", targets: ["YapSpeech"])
    ],
    dependencies: [
        .package(url: "https://github.com/argmaxinc/argmax-oss-swift.git", exact: "1.2.0")
    ],
    targets: [
        .target(name: "YapCore"),
        .target(name: "YapSpeech", dependencies: [
            .product(name: "WhisperKit", package: "argmax-oss-swift")
        ]),
        .executableTarget(name: "yapeval", dependencies: ["YapSpeech"]),
        .testTarget(name: "YapCoreTests", dependencies: ["YapCore"])
    ]
)
