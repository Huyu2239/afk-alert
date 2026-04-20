import Foundation

public struct IdleDetectionSnapshot: Sendable, Equatable {
    public let idleState: IdleState
    public let faceDetectionRequest: FaceDetectionRequest?

    public init(idleState: IdleState, faceDetectionRequest: FaceDetectionRequest?) {
        self.idleState = idleState
        self.faceDetectionRequest = faceDetectionRequest
    }
}
