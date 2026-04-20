import Foundation

public protocol LockMissRepository {
    func load() -> LockMissAggregateData
    func save(_ data: LockMissAggregateData) throws
}
