// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Vernis",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Vernis",
            path: "Sources/Vernis",
            linkerSettings: [
                .linkedFramework("Vision"),
                .linkedFramework("CoreImage"),
                .linkedFramework("UniformTypeIdentifiers"),
            ]
        ),
        .testTarget(
            name: "VernisTests",
            dependencies: ["Vernis"],
            path: "Tests/VernisTests"
        ),
    ]
)
