// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "vpnBar",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "vpnBar",
            path: "Sources"
        )
    ]
)
