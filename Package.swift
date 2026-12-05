// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "memory-pressure-gadget",
    platforms: [
        .macOS(.v26)
    ],
    products: [
        .library(
            name: "MemoryPressureCore",
            targets: ["MemoryPressureCore"]
        ),
        .executable(
            name: "MemoryPressureGadget",
            targets: ["MemoryPressureGadget"]
        ),
        .executable(
            name: "memory-pressure-gadget",
            targets: ["MemoryPressureCLI"]
        )
    ],
    targets: [
        .target(
            name: "MemoryPressureCore"
        ),
        .executableTarget(
            name: "MemoryPressureGadget",
            dependencies: ["MemoryPressureCore"]
        ),
        .executableTarget(
            name: "MemoryPressureCLI",
            dependencies: ["MemoryPressureCore"]
        ),
        .testTarget(
            name: "MemoryPressureCoreTests",
            dependencies: ["MemoryPressureCore"]
        )
    ]
)
