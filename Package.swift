// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "ScalingEngine",
    products: [.library(name: "ScalingEngine", targets: ["ScalingEngine"])],
    targets: [
        .target(name: "ScalingEngine", path: "Sources/ScalingEngine"),
        .testTarget(name: "ScalingEngineTests", dependencies: ["ScalingEngine"], path: "Tests/ScalingEngineTests")
    ]
)
