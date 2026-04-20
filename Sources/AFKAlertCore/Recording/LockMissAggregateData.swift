import Foundation

public struct LockMissAggregateData: Codable, Sendable, Equatable {
    public var confirmedIDs: Set<String>
    public var dailyCounts: [String: Int]
    public var totalCount: Int

    public init(
        confirmedIDs: Set<String> = [],
        dailyCounts: [String: Int] = [:],
        totalCount: Int = 0
    ) {
        self.confirmedIDs = confirmedIDs
        self.dailyCounts = dailyCounts
        self.totalCount = totalCount
    }
}
