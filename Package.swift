// swift-tools-version: 5.9
// ShiproomCore holds the logic of the Shiproom app that does not depend on SwiftUI: the release scenarios,
// the checklist, the prompt and hand-off links, and a model of the AI Wallet protocol used by the protocol lab.
import PackageDescription

let package = Package(
    name: "ShiproomCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "ShiproomCore", targets: ["ShiproomCore"]),
    ],
    targets: [
        .target(name: "ShiproomCore"),
        .testTarget(name: "ShiproomCoreTests", dependencies: ["ShiproomCore"]),
    ]
)
