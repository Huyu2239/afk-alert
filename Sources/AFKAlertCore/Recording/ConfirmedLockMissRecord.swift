import Foundation

public struct ConfirmedLockMissRecord: Sendable, Equatable {
    public let id: UUID
    public let occurredAt: Date
    public let confirmedAt: Date

    public init(id: UUID, occurredAt: Date, confirmedAt: Date) {
        self.id = id
        self.occurredAt = occurredAt
        self.confirmedAt = confirmedAt
    }
}
