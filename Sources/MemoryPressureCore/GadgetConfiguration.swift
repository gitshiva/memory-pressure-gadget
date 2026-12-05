import Foundation

/// Controls how memory pressure appears in the macOS menu bar.
public enum StatusBarIndicatorMode: String, Codable, CaseIterable, Sendable, Identifiable {
    case percentage
    case trafficLight
    case both

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .percentage: "Percentage"
        case .trafficLight: "Traffic Light"
        case .both: "Both"
        }
    }
}

/// Valid bounds for user-configurable sampling intervals.
public enum RefreshIntervalBounds {
    public static let minimumSeconds: Int = 1
    public static let maximumSeconds: Int = 60
    public static let defaultSeconds: Int = 5

    public static func clamp(_ seconds: Int) -> Int {
        min(maximumSeconds, max(minimumSeconds, seconds))
    }
}

/// Persistent user configuration for the gadget.
public struct GadgetConfiguration: Equatable, Codable, Sendable {
    public var indicatorMode: StatusBarIndicatorMode
    public var refreshIntervalSeconds: Int

    public init(
        indicatorMode: StatusBarIndicatorMode = .both,
        refreshIntervalSeconds: Int = RefreshIntervalBounds.defaultSeconds
    ) {
        self.indicatorMode = indicatorMode
        self.refreshIntervalSeconds = RefreshIntervalBounds.clamp(refreshIntervalSeconds)
    }

    public mutating func setRefreshInterval(_ seconds: Int) {
        refreshIntervalSeconds = RefreshIntervalBounds.clamp(seconds)
    }
}

/// Reads and writes `GadgetConfiguration` in `UserDefaults`.
public struct ConfigurationStore {
    private enum Keys {
        static let indicatorMode = "memoryPressureGadget.indicatorMode"
        static let refreshIntervalSeconds = "memoryPressureGadget.refreshIntervalSeconds"
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> GadgetConfiguration {
        let modeRaw = defaults.string(forKey: Keys.indicatorMode)
        let mode = modeRaw.flatMap(StatusBarIndicatorMode.init(rawValue:)) ?? .both

        let storedInterval = defaults.object(forKey: Keys.refreshIntervalSeconds) as? Int
        let interval = RefreshIntervalBounds.clamp(
            storedInterval ?? RefreshIntervalBounds.defaultSeconds
        )

        return GadgetConfiguration(
            indicatorMode: mode,
            refreshIntervalSeconds: interval
        )
    }

    public func save(_ configuration: GadgetConfiguration) {
        defaults.set(configuration.indicatorMode.rawValue, forKey: Keys.indicatorMode)
        defaults.set(
            RefreshIntervalBounds.clamp(configuration.refreshIntervalSeconds),
            forKey: Keys.refreshIntervalSeconds
        )
    }
}
