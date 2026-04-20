import Foundation

public struct FaceDetectionResult: Sendable, Equatable {
    public let requestID: UUID
    public let completedAt: Date
    public let outcome: FaceDetectionOutcome

    public init(requestID: UUID, completedAt: Date, outcome: FaceDetectionOutcome) {
        self.requestID = requestID
        self.completedAt = completedAt
        self.outcome = outcome
    }
}
