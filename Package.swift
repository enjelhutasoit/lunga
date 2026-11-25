// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "FarmCore", platforms: [.iOS(.v17), .macOS(.v14)], products: [.library(name: "FarmCore", targets: ["FarmCore"])], targets: [.target(name: "FarmCore", path: "App", exclude: ["PigFarmApp.swift"], sources: ["FarmCore.swift"]), .testTarget(name: "FarmCoreTests", dependencies: ["FarmCore"])])
