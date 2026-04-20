import Foundation

public final class MenuBarController {
    private let settingsStore: SettingsStore
    private let publisher: ControlStatePublisher
    private let exitCommandEmitter: AppExitCommandEmitter
    private let configuration: AppConfiguration

    public init(
        settingsStore: SettingsStore,
        publisher: ControlStatePublisher,
        exitCommandEmitter: AppExitCommandEmitter,
        configuration: AppConfiguration
    ) {
        self.settingsStore = settingsStore
        self.publisher = publisher
        self.exitCommandEmitter = exitCommandEmitter
        self.configuration = configuration
    }

    public func handle(_ action: MenuAction) {
        switch action {
        case .changeIdleThreshold(let seconds):
            updateSettings { current in
                guard let idleThreshold = IdleThreshold(seconds: seconds),
                      current.idleThreshold != idleThreshold else {
                    return current
                }
                var updated = current
                updated.idleThreshold = idleThreshold
                return updated
            }
        case .changeDetectionWindow(let seconds):
            updateSettings { current in
                guard let detectionWindow = DetectionWindow(seconds: seconds),
                      current.detectionWindow != detectionWindow else {
                    return current
                }
                var updated = current
                updated.detectionWindow = detectionWindow
                return updated
            }
        case .toggleMonitoring(let enabled):
            updateSettings { current in
                guard current.monitoringEnabled != enabled else {
                    return current
                }
                var updated = current
                updated.monitoringEnabled = enabled
                return updated
            }
        case .quitApp:
            exitCommandEmitter.emit(.requested)
        }
    }

    private func updateSettings(_ transform: (RuntimeSettings) -> RuntimeSettings) {
        let current = loadCurrentSettings()
        let updated = transform(current)

        guard updated != current else {
            return
        }

        do {
            try settingsStore.save(updated)
            publisher.publish(updated)
        } catch {
            return
        }
    }

    private func loadCurrentSettings() -> RuntimeSettings {
        settingsStore.load() ?? .init(monitoringEnabled: configuration.defaultMonitoringEnabled)
    }
}
