// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "danmark-personnummer-with-swift",
    platforms: [.macOS(.v10_15), .iOS(.v13), .tvOS(.v13), .watchOS(.v6)],
    products: [
        .library(name: "PublicProjectsDanmarkPersonnummer", targets: ["PublicProjectsDanmarkPersonnummer"]),
    ],
    targets: [
        .target(name: "PublicProjectsDanmarkPersonnummer"),
        .testTarget(name: "PublicProjectsDanmarkPersonnummerTests", dependencies: ["PublicProjectsDanmarkPersonnummer"]),
    ]
)
