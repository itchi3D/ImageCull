// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ImageCull",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "ImageCull",
            path: "Sources/ImageCull"
        )
    ]
)
