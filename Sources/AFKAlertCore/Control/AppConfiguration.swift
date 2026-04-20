import Foundation

public struct AppConfiguration: Sendable, Equatable {
    public let defaultMonitoringEnabled: Bool

    public init(defaultMonitoringEnabled: Bool) {
        self.defaultMonitoringEnabled = defaultMonitoringEnabled
    }
}
