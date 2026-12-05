import AppKit
import MemoryPressureCore
import SwiftUI

final class GadgetAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}

@main
struct MemoryPressureGadgetApp: App {
    @NSApplicationDelegateAdaptor(GadgetAppDelegate.self) private var appDelegate
    @State private var monitor = MemoryPressureMonitor()

    var body: some Scene {
        MenuBarExtra {
            MemoryPopoverView(monitor: monitor)
        } label: {
            StatusBarLabelView(
                snapshot: monitor.currentSnapshot,
                mode: monitor.configuration.indicatorMode
            )
        }
        .menuBarExtraStyle(.window)
    }
}
