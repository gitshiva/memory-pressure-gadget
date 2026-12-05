import AppKit
import MemoryPressureCore
import SwiftUI

extension MemoryPressureLevel {
    var swiftUIColor: Color {
        switch self {
        case .normal: .green
        case .warn: .yellow
        case .critical: .red
        }
    }

    var nsColor: NSColor {
        switch self {
        case .normal: .systemGreen
        case .warn: .systemYellow
        case .critical: .systemRed
        }
    }

    var symbolName: String {
        switch self {
        case .normal: "checkmark.circle.fill"
        case .warn: "exclamationmark.triangle.fill"
        case .critical: "exclamationmark.octagon.fill"
        }
    }
}

enum ByteFormatting {
    static func string(fromByteCount bytes: UInt64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useGB, .useMB]
        formatter.countStyle = .memory
        formatter.includesUnit = true
        return formatter.string(fromByteCount: Int64(clamping: bytes))
    }
}

enum TrafficLightIcon {
    /// Draws a non-template status bar dot so macOS preserves green/yellow/red color.
    @MainActor
    static func nsImage(for level: MemoryPressureLevel, diameter: CGFloat = 10) -> NSImage {
        let padding: CGFloat = 2
        let size = NSSize(width: diameter + padding * 2, height: diameter + padding * 2)
        let image = NSImage(size: size, flipped: false) { rect in
            let dotRect = rect.insetBy(dx: padding, dy: padding)
            let path = NSBezierPath(ovalIn: dotRect)

            level.nsColor.setFill()
            path.fill()

            NSColor.black.withAlphaComponent(0.22).setStroke()
            path.lineWidth = 0.75
            path.stroke()
            return true
        }
        image.isTemplate = false
        return image
    }
}
