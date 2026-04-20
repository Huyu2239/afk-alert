import Foundation

public struct TotalLockMissCount: Sendable, Equatable {
    public let value: Int

    public init(value: Int) {
        self.value = value
    }
}
