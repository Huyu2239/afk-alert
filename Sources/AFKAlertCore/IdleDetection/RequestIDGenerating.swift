import Foundation

public protocol RequestIDGenerating {
    func makeRequestID() -> UUID
}

public struct UUIDRequestIDGenerator: RequestIDGenerating {
    public init() {}

    public func makeRequestID() -> UUID {
        UUID()
    }
}
