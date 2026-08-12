// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PS5PayloadInjector",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "PS5PayloadInjector",
            targets: ["PS5PayloadInjector"]
        )
    ],
    targets: [
        .executableTarget(
            name: "PS5PayloadInjector",
            path: "Sources/PS5PayloadInjector"
        )
    ]
)
