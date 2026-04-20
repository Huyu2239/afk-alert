import Foundation

public struct LockMissCandidateEvent: Sendable, Equatable {
    public let id: UUID
    public let occurredAt: Date

    public init(id: UUID, occurredAt: Date) {
        self.id = id
        self.occurredAt = occurredAt
    }
}
