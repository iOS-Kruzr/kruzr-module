// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KruzrModule",
    platforms: [.iOS("18.6")],
    products: [
        .library(name: "KruzrModule", targets: ["KruzrModule"])
    ],
    targets: [
        .binaryTarget(name: "KruzrModule", path: "KruzrModule.xcframework")
    ]
)
