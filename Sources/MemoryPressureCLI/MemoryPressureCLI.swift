import AppKit
import Foundation
import MemoryPressureCore

@main
struct MemoryPressureCLI {
    static let version = "0.1.0"

    static func main() async {
        let options: CLIOptions
        do {
            options = try CLIOptions.parse(Array(CommandLine.arguments.dropFirst()))
        } catch {
            fputs("Error: \(error.localizedDescription)\n\n\(CLIOptions.helpText)\n", stderr)
            Foundation.exit(2)
        }

        if options.showHelp {
            print(CLIOptions.helpText)
            return
        }

        if options.showVersion {
            print("memory-pressure-gadget \(version)")
            return
        }

        if options.openApp {
            let launched = openMenuBarApp()
            if !launched {
                fputs("Could not locate MemoryPressureGadget.app. Build or install the Cask first.\n", stderr)
                Foundation.exit(1)
            }
            return
        }

        let provider = SystemMemoryMetricsProvider()

        if let watchInterval = options.watchSeconds {
            let interval = RefreshIntervalBounds.clamp(watchInterval)
            while true {
                do {
                    let snapshot = try provider.captureSnapshot()
                    try printSnapshot(snapshot, json: options.json)
                } catch {
                    fputs("Error: \(error.localizedDescription)\n", stderr)
                    Foundation.exit(1)
                }
                try? await Task.sleep(for: .seconds(interval))
            }
        } else {
            do {
                let snapshot = try provider.captureSnapshot()
                try printSnapshot(snapshot, json: options.json)
            } catch {
                fputs("Error: \(error.localizedDescription)\n", stderr)
                Foundation.exit(1)
            }
        }
    }

    private static func printSnapshot(_ snapshot: MemoryPressureSnapshot, json: Bool) throws {
        if json {
            print(try SnapshotFormatter.formatJSON(snapshot, prettyPrinted: true))
        } else {
            print(SnapshotFormatter.formatHumanReadable(snapshot))
        }
    }

    private static func openMenuBarApp() -> Bool {
        let candidates = [
            "/Applications/MemoryPressureGadget.app",
            FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Applications/MemoryPressureGadget.app").path,
            FileManager.default.currentDirectoryPath + "/dist/MemoryPressureGadget.app"
        ]

        for path in candidates where FileManager.default.fileExists(atPath: path) {
            let url = URL(fileURLWithPath: path)
            return NSWorkspace.shared.open(url)
        }
        return false
    }
}

struct CLIOptions {
    var json = false
    var watchSeconds: Int?
    var openApp = false
    var showVersion = false
    var showHelp = false

    static let helpText = """
    Usage: memory-pressure-gadget [options]

    Options:
      --json              Output current memory pressure snapshot as JSON
      --watch [seconds]   Stream updates every 1-60 seconds (default: 5)
      --open              Launch MemoryPressureGadget.app if installed
      -v, --version       Print version
      -h, --help          Show this help message
    """

    static func parse(_ arguments: [String]) throws -> CLIOptions {
        var options = CLIOptions()
        var index = 0

        while index < arguments.count {
            let arg = arguments[index]
            switch arg {
            case "--json":
                options.json = true
            case "--watch":
                if index + 1 < arguments.count, let value = Int(arguments[index + 1]) {
                    options.watchSeconds = RefreshIntervalBounds.clamp(value)
                    index += 1
                } else {
                    options.watchSeconds = RefreshIntervalBounds.defaultSeconds
                }
            case "--open":
                options.openApp = true
            case "-v", "--version":
                options.showVersion = true
            case "-h", "--help":
                options.showHelp = true
            default:
                throw CLIParseError.unknownFlag(arg)
            }
            index += 1
        }

        return options
    }
}

enum CLIParseError: Error, LocalizedError {
    case unknownFlag(String)

    var errorDescription: String? {
        switch self {
        case let .unknownFlag(flag):
            "Unknown option '\(flag)'."
        }
    }
}
