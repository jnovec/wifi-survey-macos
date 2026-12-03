// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "wifi-survey-macos",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "wifi-survey", targets: ["WiFiSurvey"])],
    targets: [.executableTarget(name: "WiFiSurvey")]
)
