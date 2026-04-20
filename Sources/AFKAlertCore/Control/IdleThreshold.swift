import Foundation

public struct IdleThreshold: Codable, Sendable, Equatable {
    public static let defaultValue = IdleThreshold(seconds: 15)!

    public let seconds: TimeInterval

    public init?(seconds: TimeInterval) {
        guard seconds > 0 else {
            return nil
        }
        self.seconds = seconds
    }
}
