import Foundation

public struct LockCommandContext: Sendable, Equatable {
    public let startedAt: Date
    public let terminationStatus: Int32

    public init(startedAt: Date, terminationStatus: Int32) {
        self.startedAt = startedAt
        self.terminationStatus = terminationStatus
    }
}
