// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Ristretto",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Ristretto", path: "Sources/Ristretto"),
        .testTarget(name: "RistrettoTests", dependencies: ["Ristretto"], path: "Tests/RistrettoTests"),
    ]
)
