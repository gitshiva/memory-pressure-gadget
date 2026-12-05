import AppKit
import MemoryPressureCore
import SwiftUI

struct MemoryPopoverView: View {
    @Bindable var monitor: MemoryPressureMonitor
    @State private var showSettings = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection

            if let error = monitor.lastError {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            PressureHistoryChartView(
                samples: monitor.history.samples,
                stats: monitor.history.stats
            )

            if let snapshot = monitor.currentSnapshot {
                breakdownSection(snapshot.breakdown)
            }

            Divider()

            DisclosureGroup("Settings", isExpanded: $showSettings) {
                settingsSection
                    .padding(.top, 6)
            }
            .font(.subheadline.weight(.medium))

            Divider()

            footerSection
        }
        .padding(14)
        .frame(width: 340)
    }

    private var headerSection: some View {
        HStack(alignment: .center, spacing: 10) {
            let level = monitor.currentSnapshot?.level ?? .normal

            VStack(alignment: .leading, spacing: 3) {
                Text("Memory Pressure")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Text(monitor.currentSnapshot?.formattedPercentage ?? "--%")
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .monospacedDigit()

                    Label(level.displayName, systemImage: level.symbolName)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(level.swiftUIColor.opacity(0.18), in: Capsule())
                        .foregroundStyle(level.swiftUIColor)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Button {
                    monitor.refreshNow()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .help("Refresh now")
                .accessibilityLabel("Refresh memory pressure now")

                if let timestamp = monitor.currentSnapshot?.timestamp {
                    Text(timestamp, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
        }
    }

    private func breakdownSection(_ breakdown: MemoryBreakdown) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Memory Breakdown")
                .font(.headline)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), alignment: .leading),
                    GridItem(.flexible(), alignment: .leading)
                ],
                spacing: 6
            ) {
                metricTile("App Memory", bytes: breakdown.appBytes)
                metricTile("Wired", bytes: breakdown.wiredBytes)
                metricTile("Compressed", bytes: breakdown.compressedBytes)
                metricTile("Cached", bytes: breakdown.cachedBytes)
                metricTile("Swap Used", bytes: breakdown.swapUsedBytes)
                metricTile("Physical RAM", bytes: breakdown.totalBytes)
            }
        }
    }

    private func metricTile(_ label: String, bytes: UInt64) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(ByteFormatting.string(fromByteCount: bytes))
                .font(.caption.weight(.medium))
                .monospacedDigit()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 6))
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Menu Bar Indicator")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Picker(
                    "Menu Bar Indicator",
                    selection: Binding(
                        get: { monitor.configuration.indicatorMode },
                        set: { monitor.updateIndicatorMode($0) }
                    )
                ) {
                    ForEach(StatusBarIndicatorMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Refresh Interval")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(monitor.configuration.refreshIntervalSeconds)s")
                        .font(.caption.weight(.medium))
                        .monospacedDigit()
                }

                Slider(
                    value: Binding(
                        get: { Double(monitor.configuration.refreshIntervalSeconds) },
                        set: { monitor.updateRefreshInterval(Int($0.rounded())) }
                    ),
                    in: Double(RefreshIntervalBounds.minimumSeconds)...Double(RefreshIntervalBounds.maximumSeconds),
                    step: 1
                )
                .accessibilityLabel("Refresh interval in seconds")
            }

            Toggle(
                "Launch at Login",
                isOn: Binding(
                    get: { monitor.isLaunchAtLoginEnabled },
                    set: { monitor.setLaunchAtLogin($0) }
                )
            )
            .font(.caption)

            if let launchError = monitor.launchAtLoginError {
                Text(launchError)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var footerSection: some View {
        HStack {
            Button("Clear History") {
                monitor.clearHistory()
            }
            .buttonStyle(.borderless)
            .font(.caption)

            Spacer()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.borderless)
            .font(.caption)
            .keyboardShortcut("q")
        }
    }
}
