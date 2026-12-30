// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "RiceMathPressure",
    products: [
        .library(name: "RiceMathPressure", targets: ["RiceMathPressure"]),
        .executable(name: "RiceMathPressureExample", targets: ["RiceMathPressureExample"]),
    ],
    targets: [
        .systemLibrary(name: "CRiceMathPressure", path: "Sources/CRiceMathPressure"),
        .target(name: "RiceMathPressure", dependencies: ["CRiceMathPressure"]),
        .executableTarget(
            name: "RiceMathPressureExample",
            dependencies: ["RiceMathPressure"]
        ),
        .testTarget(
            name: "RiceMathPressureTests",
            dependencies: ["RiceMathPressure"],
            path: "tests/RiceMathPressureTests"
        ),
    ],
    swiftLanguageModes: [.v6]
)
