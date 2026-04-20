import Foundation

public struct DailyLockMissCount: Sendable, Equatable {
    public let value: Int

    public init(value: Int) {
        self.value = value
    }
}
