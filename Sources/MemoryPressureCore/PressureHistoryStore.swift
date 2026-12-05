import Foundation

/// Aggregate statistics calculated across the retained history window.
public struct PressureHistoryStats: Equatable, Sendable {
    public let minPercentage: Int
    public let maxPercentage: Int
    public let averagePercentage: Double
    public let peakLevel: MemoryPressureLevel
}

/// Bounded chronological buffer of recent memory pressure snapshots for chart rendering.
public struct PressureHistoryBuffer: Equatable, Sendable {
    public let capacity: Int
    public private(set) var samples: [MemoryPressureSnapshot]

    public init(capacity: Int = 120, initialSamples: [MemoryPressureSnapshot] = []) {
        let validCapacity = max(1, capacity)
        self.capacity = validCapacity
        if initialSamples.count > validCapacity {
            self.samples = Array(initialSamples.suffix(validCapacity))
        } else {
            self.samples = initialSamples
        }
    }

    public mutating func append(_ snapshot: MemoryPressureSnapshot) {
        samples.append(snapshot)
        if samples.count > capacity {
            samples.removeFirst(samples.count - capacity)
        }
    }

    public mutating func clear() {
        samples.removeAll()
    }

    public var latest: MemoryPressureSnapshot? {
        samples.last
    }

    public var stats: PressureHistoryStats? {
        guard let first = samples.first else { return nil }
        var minValue = first.pressurePercentage
        var maxValue = first.pressurePercentage
        var total = 0
        var peak = first.level

        for sample in samples {
            minValue = min(minValue, sample.pressurePercentage)
            maxValue = max(maxValue, sample.pressurePercentage)
            total += sample.pressurePercentage
            if sample.level > peak {
                peak = sample.level
            }
        }

        return PressureHistoryStats(
            minPercentage: minValue,
            maxPercentage: maxValue,
            averagePercentage: Double(total) / Double(samples.count),
            peakLevel: peak
        )
    }
}
