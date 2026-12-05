import Foundation

/// Shared human-readable and JSON formatting helpers for CLI and diagnostics.
public enum SnapshotFormatter {
    public static func formatHumanReadable(_ snapshot: MemoryPressureSnapshot) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useGB, .useMB]
        formatter.countStyle = .memory

        let breakdown = snapshot.breakdown
        let lines = [
            "Memory Pressure: \(snapshot.formattedPercentage) (\(snapshot.level.displayName))",
            "Physical RAM:    \(formatBytes(breakdown.totalBytes, formatter: formatter))",
            "App Memory:      \(formatBytes(breakdown.appBytes, formatter: formatter))",
            "Wired:           \(formatBytes(breakdown.wiredBytes, formatter: formatter))",
            "Compressed:      \(formatBytes(breakdown.compressedBytes, formatter: formatter))",
            "Cached:          \(formatBytes(breakdown.cachedBytes, formatter: formatter))",
            "Swap Used:       \(formatBytes(breakdown.swapUsedBytes, formatter: formatter)) / \(formatBytes(breakdown.swapTotalBytes, formatter: formatter))"
        ]
        return lines.joined(separator: "\n")
    }

    public static func formatJSON(
        _ snapshot: MemoryPressureSnapshot,
        prettyPrinted: Bool = true
    ) throws -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if prettyPrinted {
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        } else {
            encoder.outputFormatting = [.sortedKeys]
        }
        let data = try encoder.encode(snapshot)
        return String(decoding: data, as: UTF8.self)
    }

    private static func formatBytes(_ bytes: UInt64, formatter: ByteCountFormatter) -> String {
        formatter.string(fromByteCount: Int64(clamping: bytes))
    }
}
