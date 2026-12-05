import Foundation

/// Represents the macOS kernel memory pressure state.
public enum MemoryPressureLevel: String, Codable, Sendable, CaseIterable, Comparable {
    case normal
    case warn
    case critical

    /// Creates a pressure level from Darwin's `kern.memorystatus_vm_pressure_level` value.
    ///
    /// Darwin defines: `1` = normal, `2` = warn, `4` = critical.
    public init(kernelValue: Int32) {
        switch kernelValue {
        case 4...:
            self = .critical
        case 2, 3:
            self = .warn
        default:
            self = .normal
        }
    }

    /// Infers a pressure level from a `0...100` pressure percentage when kernel state is unavailable.
    public init(pressurePercentage: Double) {
        switch pressurePercentage {
        case 80...:
            self = .critical
        case 55...:
            self = .warn
        default:
            self = .normal
        }
    }

    public var displayName: String {
        switch self {
        case .normal: "Normal"
        case .warn: "Warn"
        case .critical: "Critical"
        }
    }

    public var severityRank: Int {
        switch self {
        case .normal: 0
        case .warn: 1
        case .critical: 2
        }
    }

    public var accessibilityDescription: String {
        switch self {
        case .normal: "Normal memory pressure"
        case .warn: "Elevated memory pressure warning"
        case .critical: "Critical memory pressure"
        }
    }

    public static func < (lhs: MemoryPressureLevel, rhs: MemoryPressureLevel) -> Bool {
        lhs.severityRank < rhs.severityRank
    }
}
