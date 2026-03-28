// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GhistxUI",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "GhistxUI",
            path: "Sources/GhistxUI",
            linkerSettings: [
                .linkedLibrary("sqlite3")
            ]
        )
    ]
)
