import MemoryPressureCore
import SwiftUI

struct StatusBarLabelView: View {
    let snapshot: MemoryPressureSnapshot?
    let mode: StatusBarIndicatorMode

    var body: some View {
        let level = snapshot?.level ?? .normal
        let percentageText = snapshot?.formattedPercentage ?? "--%"

        HStack(spacing: 4) {
            if mode == .trafficLight || mode == .both {
                Image(nsImage: TrafficLightIcon.nsImage(for: level))
            }
            if mode == .percentage || mode == .both {
                Text(percentageText)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .monospacedDigit()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText(snapshot: snapshot))
    }

    private func accessibilityText(snapshot: MemoryPressureSnapshot?) -> String {
        guard let snapshot else {
            return "Memory pressure unavailable"
        }
        return "Memory pressure \(snapshot.pressurePercentage) percent, \(snapshot.level.displayName)"
    }
}
