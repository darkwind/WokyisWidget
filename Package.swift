// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WokyisWidget",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "WokyisWidget", targets: ["WokyisWidget"])
    ],
    targets: [
        .executableTarget(
            name: "WokyisWidget",
            path: "Sources/WokyisWidget",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("IOKit"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("AudioToolbox")
            ]
        )
    ]
)
