import Foundation

public struct FeedbackContent: Sendable, Equatable {
    public let title: String
    public let message: String
    public let accessibilityLabel: String

    public init(title: String, message: String, accessibilityLabel: String) {
        self.title = title
        self.message = message
        self.accessibilityLabel = accessibilityLabel
    }
}
