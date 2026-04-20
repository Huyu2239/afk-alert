import Foundation

public enum LockMissCandidate: Sendable, Equatable {
    case none
    case candidate(LockMissCandidateEvent)
}
