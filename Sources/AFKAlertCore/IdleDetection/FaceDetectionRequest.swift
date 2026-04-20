import Foundation

public struct FaceDetectionRequest: Sendable, Equatable {
    public let requestID: UUID
    public let requestedAt: Date

    public init(requestID: UUID, requestedAt: Date) {
        self.requestID = requestID
        self.requestedAt = requestedAt
    }
}
