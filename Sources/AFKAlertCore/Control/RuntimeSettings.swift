import Foundation

public struct RuntimeSettings: Codable, Sendable, Equatable {
    public var idleThreshold: IdleThreshold
    public var detectionWindow: DetectionWindow
    public var monitoringEnabled: Bool

    public init(
        idleThreshold: IdleThreshold = .defaultValue,
        detectionWindow: DetectionWindow = .defaultValue,
        monitoringEnabled: Bool
    ) {
        self.idleThreshold = idleThreshold
        self.detectionWindow = detectionWindow
        self.monitoringEnabled = monitoringEnabled
    }
}
