import Foundation

public enum MenuAction: Sendable, Equatable {
    case changeIdleThreshold(TimeInterval)
    case changeDetectionWindow(TimeInterval)
    case toggleMonitoring(Bool)
    case quitApp
}
