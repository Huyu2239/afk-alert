import Foundation

public final class MenuBarFeedbackSurface: PresentationSurface {
    public private(set) var lastContent: FeedbackContent?

    public init() {}

    public func render(_ content: FeedbackContent) throws {
        lastContent = content
    }
}
