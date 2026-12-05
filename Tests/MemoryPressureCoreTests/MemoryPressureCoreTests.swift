import Foundation
import Testing
@testable import MemoryPressureCore

@Suite("MemoryPressureCore")
struct MemoryPressureCoreTests {
    @Test("Kernel pressure values map to expected levels")
    func kernelLevelMapping() {
        #expect(MemoryPressureLevel(kernelValue: 1) == .normal)
        #expect(MemoryPressureLevel(kernelValue: 2) == .warn)
        #expect(MemoryPressureLevel(kernelValue: 3) == .warn)
        #expect(MemoryPressureLevel(kernelValue: 4) == .critical)
        #expect(MemoryPressureLevel.normal < MemoryPressureLevel.warn)
        #expect(MemoryPressureLevel.warn < MemoryPressureLevel.critical)
    }

    @Test("Fallback pressure percentage calculates and clamps safely")
    func breakdownFallbackCalculations() {
        let normal = MemoryBreakdown(
            totalBytes: 1_000,
            appBytes: 200,
            wiredBytes: 150,
            compressedBytes: 50,
            cachedBytes: 300,
            freeBytes: 300,
            swapUsedBytes: 0,
            swapTotalBytes: 0
        )
        #expect(normal.usedBytes == 400)
        #expect(normal.fallbackPressurePercentage == 40.0)

        let zeroTotal = MemoryBreakdown(
            totalBytes: 0,
            appBytes: 100,
            wiredBytes: 100,
            compressedBytes: 100,
            cachedBytes: 0,
            freeBytes: 0,
            swapUsedBytes: 0,
            swapTotalBytes: 0
        )
        #expect(zeroTotal.usedBytes == 0)
        #expect(zeroTotal.fallbackPressurePercentage == 0.0)
    }

    @Test("Snapshot clamps percentages and formats compact display")
    func snapshotClampingAndFormatting() {
        let breakdown = MemoryBreakdown(
            totalBytes: 16_000_000_000,
            appBytes: 1_000_000_000,
            wiredBytes: 400_000_000,
            compressedBytes: 40_000_000,
            cachedBytes: 2_000_000_000,
            freeBytes: 12_560_000_000,
            swapUsedBytes: 0,
            swapTotalBytes: 0
        )

        let ninePercent = MemoryPressureSnapshot(
            level: .normal,
            exactPercentage: 9.0,
            breakdown: breakdown
        )
        #expect(ninePercent.pressurePercentage == 9)
        #expect(ninePercent.formattedPercentage == "9%")

        let overLimit = MemoryPressureSnapshot(
            level: .critical,
            exactPercentage: 125.0,
            breakdown: breakdown
        )
        #expect(overLimit.pressurePercentage == 100)

        let negative = MemoryPressureSnapshot(
            level: .normal,
            exactPercentage: -4.0,
            breakdown: breakdown
        )
        #expect(negative.pressurePercentage == 0)
    }

    @Test("History buffer enforces capacity and computes aggregate stats")
    func historyBufferRetentionAndStats() {
        var buffer = PressureHistoryBuffer(capacity: 3)
        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)

        for index in 0..<5 {
            let percentage = Double((index + 1) * 10)
            let level: MemoryPressureLevel = index >= 3 ? .warn : .normal
            let snapshot = makeSnapshot(
                timestamp: baseDate.addingTimeInterval(Double(index)),
                level: level,
                percentage: percentage
            )
            buffer.append(snapshot)
        }

        #expect(buffer.samples.count == 3)
        #expect(buffer.samples.map(\.pressurePercentage) == [30, 40, 50])
        #expect(buffer.latest?.pressurePercentage == 50)

        let stats = buffer.stats
        #expect(stats?.minPercentage == 30)
        #expect(stats?.maxPercentage == 50)
        #expect(stats?.averagePercentage == 40.0)
        #expect(stats?.peakLevel == .warn)

        buffer.clear()
        #expect(buffer.samples.isEmpty)
        #expect(buffer.stats == nil)
    }

    @Test("Refresh interval clamps to 1...60 and configuration persists")
    func configurationPersistenceAndClamping() {
        #expect(RefreshIntervalBounds.clamp(0) == 1)
        #expect(RefreshIntervalBounds.clamp(-10) == 1)
        #expect(RefreshIntervalBounds.clamp(1) == 1)
        #expect(RefreshIntervalBounds.clamp(60) == 60)
        #expect(RefreshIntervalBounds.clamp(120) == 60)

        let suiteName = "com.gitshiva.memory-pressure-gadget.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = ConfigurationStore(defaults: defaults)
        let saved = GadgetConfiguration(indicatorMode: .trafficLight, refreshIntervalSeconds: 90)
        store.save(saved)

        let loaded = store.load()
        #expect(loaded.indicatorMode == .trafficLight)
        #expect(loaded.refreshIntervalSeconds == 60)
    }

    @Test("Formatter outputs readable summary and valid JSON")
    func snapshotFormatting() throws {
        let snapshot = makeSnapshot(timestamp: Date(), level: .normal, percentage: 9.0)
        let human = SnapshotFormatter.formatHumanReadable(snapshot)
        #expect(human.contains("Memory Pressure: 9% (Normal)"))

        let jsonString = try SnapshotFormatter.formatJSON(snapshot)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(MemoryPressureSnapshot.self, from: Data(jsonString.utf8))
        #expect(decoded.pressurePercentage == 9)
        #expect(decoded.level == .normal)
    }

    @Test("SystemMemoryMetricsProvider captures valid live macOS metrics")
    func liveSystemProviderSmokeTest() throws {
        let provider = SystemMemoryMetricsProvider()
        let snapshot = try provider.captureSnapshot()

        #expect(snapshot.breakdown.totalBytes > 0)
        #expect((0...100).contains(snapshot.pressurePercentage))
        #expect(MemoryPressureLevel.allCases.contains(snapshot.level))
    }

    private func makeSnapshot(
        timestamp: Date,
        level: MemoryPressureLevel,
        percentage: Double
    ) -> MemoryPressureSnapshot {
        let breakdown = MemoryBreakdown(
            totalBytes: 16_000_000_000,
            appBytes: 2_000_000_000,
            wiredBytes: 1_000_000_000,
            compressedBytes: 500_000_000,
            cachedBytes: 2_000_000_000,
            freeBytes: 10_500_000_000,
            swapUsedBytes: 0,
            swapTotalBytes: 0
        )
        return MemoryPressureSnapshot(
            timestamp: timestamp,
            level: level,
            exactPercentage: percentage,
            breakdown: breakdown
        )
    }
}
