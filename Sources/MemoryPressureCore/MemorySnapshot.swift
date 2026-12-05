import Foundation

/// Byte-level breakdown of physical RAM and swap usage on macOS.
public struct MemoryBreakdown: Equatable, Codable, Sendable {
    public let totalBytes: UInt64
    public let appBytes: UInt64
    public let wiredBytes: UInt64
    public let compressedBytes: UInt64
    public let cachedBytes: UInt64
    public let freeBytes: UInt64
    public let swapUsedBytes: UInt64
    public let swapTotalBytes: UInt64

    public init(
        totalBytes: UInt64,
        appBytes: UInt64,
        wiredBytes: UInt64,
        compressedBytes: UInt64,
        cachedBytes: UInt64,
        freeBytes: UInt64,
        swapUsedBytes: UInt64,
        swapTotalBytes: UInt64
    ) {
        self.totalBytes = totalBytes
        self.appBytes = appBytes
        self.wiredBytes = wiredBytes
        self.compressedBytes = compressedBytes
        self.cachedBytes = cachedBytes
        self.freeBytes = freeBytes
        self.swapUsedBytes = swapUsedBytes
        self.swapTotalBytes = swapTotalBytes
    }

    /// Total non-reclaimable active memory (`app + wired + compressed`), clamped to `totalBytes`.
    public var usedBytes: UInt64 {
        min(totalBytes, appBytes.saturatingAdd(wiredBytes).saturatingAdd(compressedBytes))
    }

    /// Fallback pressure percentage (`0...100`) derived from `vm_statistics64` counts.
    public var fallbackPressurePercentage: Double {
        guard totalBytes > 0 else { return 0 }
        let ratio = (Double(usedBytes) / Double(totalBytes)) * 100.0
        return min(100.0, max(0.0, ratio))
    }
}

/// Point-in-time memory pressure sample captured from macOS.
public struct MemoryPressureSnapshot: Equatable, Codable, Sendable, Identifiable {
    public let id: UUID
    public let timestamp: Date
    public let level: MemoryPressureLevel
    public let pressurePercentage: Int
    public let exactPercentage: Double
    public let availablePercentage: Int?
    public let breakdown: MemoryBreakdown

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        level: MemoryPressureLevel,
        exactPercentage: Double,
        availablePercentage: Int? = nil,
        breakdown: MemoryBreakdown
    ) {
        let clamped = min(100.0, max(0.0, exactPercentage))
        self.id = id
        self.timestamp = timestamp
        self.level = level
        self.exactPercentage = clamped
        self.pressurePercentage = Int(clamped.rounded())
        self.availablePercentage = availablePercentage
        self.breakdown = breakdown
    }

    /// Formatted compact percentage string for status bar display, e.g. `"9%"`.
    public var formattedPercentage: String {
        "\(pressurePercentage)%"
    }
}

private extension UInt64 {
    func saturatingAdd(_ other: UInt64) -> UInt64 {
        let (result, overflow) = addingReportingOverflow(other)
        return overflow ? UInt64.max : result
    }
}
