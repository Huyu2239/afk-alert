import Foundation

public struct RecordingOutput: Sendable, Equatable {
    public let confirmedRecord: ConfirmedLockMissRecord?
    public let dailyLockMissCount: DailyLockMissCount
    public let totalLockMissCount: TotalLockMissCount
    public let updatedData: LockMissAggregateData

    public init(
        confirmedRecord: ConfirmedLockMissRecord?,
        dailyLockMissCount: DailyLockMissCount,
        totalLockMissCount: TotalLockMissCount,
        updatedData: LockMissAggregateData
    ) {
        self.confirmedRecord = confirmedRecord
        self.dailyLockMissCount = dailyLockMissCount
        self.totalLockMissCount = totalLockMissCount
        self.updatedData = updatedData
    }

    public static func from(
        existing: LockMissAggregateData,
        now: Date,
        calculator: DailyAggregationCalculator = DailyAggregationCalculator()
    ) -> RecordingOutput {
        let dayKey = calculator.dayKey(for: now)
        return .init(
            confirmedRecord: nil,
            dailyLockMissCount: .init(value: existing.dailyCounts[dayKey, default: 0]),
            totalLockMissCount: .init(value: existing.totalCount),
            updatedData: existing
        )
    }
}
