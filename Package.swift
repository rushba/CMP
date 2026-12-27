// swift-tools-version: 6.0
import Foundation
import PackageDescription

// The Command Line Tools without Xcode do not pass their Swift Testing macro plugin to every compile step.
func commandLineToolsTestingFlags() -> [SwiftSetting] {
    #if os(macOS)
    let files = FileManager.default
    let selected = [
        Context.environment["DEVELOPER_DIR"],
        try? files.destinationOfSymbolicLink(atPath: "/var/db/xcode_select_link"),
    ]
    // The link may point to a removed Xcode; macOS then uses the Command Line Tools.
    let developerFolder = selected.compactMap { $0 }.first { files.fileExists(atPath: $0) }
        ?? "/Library/Developer/CommandLineTools"
    let plugins = developerFolder + "/usr/lib/swift/host/plugins/testing"
    return files.fileExists(atPath: plugins) ? [.unsafeFlags(["-plugin-path", plugins])] : []
    #else
    return []
    #endif
}

let package = Package(
    name: "PreferansEngine",
    products: [
        .library(name: "PreferansEngine", targets: ["PreferansEngine"]),
    ],
    targets: [
        .target(name: "PreferansEngine"),
        .testTarget(
            name: "PreferansEngineTests",
            dependencies: ["PreferansEngine"],
            swiftSettings: commandLineToolsTestingFlags()
        ),
    ]
)
