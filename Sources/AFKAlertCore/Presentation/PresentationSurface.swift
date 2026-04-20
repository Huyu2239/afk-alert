import Foundation

public protocol PresentationSurface {
    func render(_ content: FeedbackContent) throws
}
