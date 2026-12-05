import Charts
import MemoryPressureCore
import SwiftUI

struct PressureHistoryChartView: View {
    let samples: [MemoryPressureSnapshot]
    let stats: PressureHistoryStats?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Pressure History")
                    .font(.headline)
                Spacer()
                if let stats {
                    Text("Min \(stats.minPercentage)% · Avg \(Int(stats.averagePercentage.rounded()))% · Max \(stats.maxPercentage)%")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            if samples.count < 2 {
                VStack(spacing: 4) {
                    Image(systemName: "chart.xyaxis.line")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    Text("Collecting history samples…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 110)
                .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
            } else {
                let currentLevel = samples.last?.level ?? .normal
                Chart(samples) { sample in
                    AreaMark(
                        x: .value("Time", sample.timestamp),
                        y: .value("Pressure", sample.pressurePercentage)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                currentLevel.swiftUIColor.opacity(0.35),
                                currentLevel.swiftUIColor.opacity(0.03)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Time", sample.timestamp),
                        y: .value("Pressure", sample.pressurePercentage)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(currentLevel.swiftUIColor)
                    .lineStyle(StrokeStyle(lineWidth: 2))
                }
                .chartYScale(domain: 0...100)
                .chartYAxis {
                    AxisMarks(values: [0, 50, 100]) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        AxisValueLabel {
                            if let intValue = value.as(Int.self) {
                                Text("\(intValue)%")
                                    .font(.caption2)
                            }
                        }
                    }
                }
                .chartXAxis(.hidden)
                .frame(height: 110)
                .accessibilityLabel("Memory pressure history chart")
            }
        }
    }
}
