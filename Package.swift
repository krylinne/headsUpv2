// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "headsUpv2",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "headsUpv2",
            path: "code",
            exclude: ["settingsold.swift.bak"]
        )
    ]
)
