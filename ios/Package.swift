// swift-tools-version:5.9
// HOST-ONLY TEST HARNESS (not part of the iOS app build).
// Compiles the app's platform-independent sources (Core/* + App/AppModel.swift) as a macOS module
// named "PantryPlan" and runs the unchanged PantryPlanTests with `swift test` on the Mac itself.
// No simulator, no test host app, no DTServiceHub. The Xcode project ignores this file.
import PackageDescription

let package = Package(
    name: "PantryPlanLogic",
    platforms: [.macOS(.v14)],
    targets: [
        .target(
            name: "PantryPlan",
            path: "PantryPlan",
            exclude: ["Views", "App/PantryPlanApp.swift", "Assets.xcassets", "PrivacyInfo.xcprivacy", "DinnerExamplePhotoCredits.json"]),
        .testTarget(
            name: "PantryPlanTests",
            dependencies: ["PantryPlan"],
            path: "PantryPlanTests"),
    ]
)
