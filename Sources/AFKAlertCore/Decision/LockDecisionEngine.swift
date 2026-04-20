import Foundation

public struct LockDecisionEngine {
    public init() {}

    public func evaluate(
        idleState: IdleState?,
        faceDetectionResult: FaceDetectionResult?,
        sessionLockState: SessionLockState?
    ) -> DecisionSnapshot {
        guard idleState == .idle,
              sessionLockState == .unlocked,
              let faceDetectionResult,
              faceDetectionResult.outcome == .faceAbsent else {
            return .init(lockRequired: .notRequired, lockMissCandidate: .none)
        }

        let candidate = LockMissCandidateEvent(
            id: faceDetectionResult.requestID,
            occurredAt: faceDetectionResult.completedAt
        )
        return .init(lockRequired: .required, lockMissCandidate: .candidate(candidate))
    }
}
