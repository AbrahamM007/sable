// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KORA",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .executable(name: "KORA", targets: ["KORA"])
    ],
    targets: [
        .executableTarget(
            name: "KORA",
            path: "Sources/KORA",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("Metal"),
                .linkedFramework("MetalKit"),
                .linkedFramework("AVKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("UniformTypeIdentifiers"),
                .linkedFramework("WebKit"),
                .linkedFramework("PDFKit")
            ]
        )
    ]
)
