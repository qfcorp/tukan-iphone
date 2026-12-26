// swift-tools-version:6.0
import PackageDescription
let package = Package(name: "exp", platforms: [.macOS(.v13)],
    dependencies: [.package(url: "https://github.com/HaishinKit/HaishinKit.swift", exact: "2.3.0")],
    targets: [.executableTarget(name: "exp", dependencies: [
        .product(name: "HaishinKit", package: "HaishinKit.swift"), .product(name: "RTMPHaishinKit", package: "HaishinKit.swift"),
        .product(name: "SRTHaishinKit", package: "HaishinKit.swift")], swiftSettings: [.swiftLanguageMode(.v5)])])
