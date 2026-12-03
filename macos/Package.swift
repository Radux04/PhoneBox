// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "PhoneBoxMac",
    platforms: [.macOS(.v15)],
    targets: [.executableTarget(name: "PhoneBoxMac", exclude: ["Resources"])],
    swiftLanguageModes: [.v5]
)
