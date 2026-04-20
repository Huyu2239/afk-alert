import Foundation

public final class IdleDetectionCoordinator {
    private let idleTimeProvider: IdleTimeProviding
    private let requestIDGenerator: RequestIDGenerating
    private var currentState: IdleState = .active

    public init(
        idleTimeProvider: IdleTimeProviding,
        requestIDGenerator: RequestIDGenerating = UUIDRequestIDGenerator()
    ) {
        self.idleTimeProvider = idleTimeProvider
        self.requestIDGenerator = requestIDGenerator
    }

    public func evaluate(
        now: Date = Date(),
        idleThreshold: TimeInterval,
        monitoringEnabled: Bool
    ) -> IdleDetectionSnapshot {
        guard monitoringEnabled, idleThreshold > 0 else {
            currentState = .active
            return .init(idleState: .active, faceDetectionRequest: nil)
        }

        guard let idleSeconds = idleTimeProvider.fetchIdleSeconds(), idleSeconds >= 0 else {
            currentState = .active
            return .init(idleState: .active, faceDetectionRequest: nil)
        }

        let nextState: IdleState = idleSeconds >= idleThreshold ? .idle : .active
        let request: FaceDetectionRequest?

        if currentState == .active, nextState == .idle {
            request = .init(requestID: requestIDGenerator.makeRequestID(), requestedAt: now)
        } else {
            request = nil
        }

        currentState = nextState
        return .init(idleState: nextState, faceDetectionRequest: request)
    }
}
