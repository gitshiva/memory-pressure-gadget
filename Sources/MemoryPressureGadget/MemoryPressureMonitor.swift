import Dispatch
import Foundation
import MemoryPressureCore
import Observation
import ServiceManagement

@Observable
@MainActor
final class MemoryPressureMonitor {
    private(set) var currentSnapshot: MemoryPressureSnapshot?
    private(set) var history: PressureHistoryBuffer
    private(set) var lastError: String?
    private(set) var launchAtLoginError: String?

    var configuration: GadgetConfiguration

    private let provider: any MemoryMetricsProviding
    private let configurationStore: ConfigurationStore
    private var pollingTask: Task<Void, Never>?
    private var pressureSource: DispatchSourceMemoryPressure?

    init(
        provider: any MemoryMetricsProviding = SystemMemoryMetricsProvider(),
        configurationStore: ConfigurationStore = ConfigurationStore(),
        historyCapacity: Int = 120
    ) {
        self.provider = provider
        self.configurationStore = configurationStore
        self.configuration = configurationStore.load()
        self.history = PressureHistoryBuffer(capacity: historyCapacity)
        refreshNow()
        startMonitoring()
    }

    var isLaunchAtLoginEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    func refreshNow() {
        do {
            let snapshot = try provider.captureSnapshot()
            currentSnapshot = snapshot
            history.append(snapshot)
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }

    func updateIndicatorMode(_ mode: StatusBarIndicatorMode) {
        guard configuration.indicatorMode != mode else { return }
        configuration.indicatorMode = mode
        configurationStore.save(configuration)
    }

    func updateRefreshInterval(_ seconds: Int) {
        let clamped = RefreshIntervalBounds.clamp(seconds)
        guard configuration.refreshIntervalSeconds != clamped else { return }
        configuration.setRefreshInterval(clamped)
        configurationStore.save(configuration)
        restartPollingLoop()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLoginError = "Launch at Login requires running from an installed .app bundle."
        }
    }

    func clearHistory() {
        history.clear()
        if let currentSnapshot {
            history.append(currentSnapshot)
        }
    }

    private func startMonitoring() {
        setupKernelPressureObserver()
        restartPollingLoop()
    }

    private func setupKernelPressureObserver() {
        let source = DispatchSource.makeMemoryPressureSource(
            eventMask: [.normal, .warning, .critical],
            queue: .main
        )
        source.setEventHandler { [weak self] in
            Task { @MainActor in
                self?.refreshNow()
            }
        }
        source.resume()
        pressureSource = source
    }

    private func restartPollingLoop() {
        pollingTask?.cancel()
        let intervalSeconds = configuration.refreshIntervalSeconds
        pollingTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(intervalSeconds))
                guard !Task.isCancelled else { break }
                self?.refreshNow()
            }
        }
    }
}
