// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ExpenseTrackerCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "ExpenseTrackerCore",
            targets: ["ExpenseTrackerCore"]
        )
    ],
    targets: [
        .target(
            name: "ExpenseTrackerCore",
            path: "Sources/ExpenseTrackerCore",
            linkerSettings: [
                .linkedLibrary("z"),
                .linkedLibrary("sqlite3")
            ]
        ),
        .testTarget(
            name: "ExpenseTrackerCoreTests",
            dependencies: ["ExpenseTrackerCore"],
            path: "Tests/ExpenseTrackerCoreTests"
        )
    ]
)
