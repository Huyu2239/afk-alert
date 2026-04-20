import Foundation

public struct DecisionSnapshot: Sendable, Equatable {
    public let lockRequired: LockRequired
    public let lockMissCandidate: LockMissCandidate

    public init(lockRequired: LockRequired, lockMissCandidate: LockMissCandidate) {
        self.lockRequired = lockRequired
        self.lockMissCandidate = lockMissCandidate
    }
}
