import Foundation

public final class NotificationFeedbackSurface: PresentationSurface {
    public private(set) var lastContent: FeedbackContent?

    public init() {}

    public func render(_ content: FeedbackContent) throws {
        lastContent = content
    }
}
