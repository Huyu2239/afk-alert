import Foundation

public final class LockMissRecordingService {
    private let calculator: DailyAggregationCalculator

    public init(calculator: DailyAggregationCalculator = DailyAggregationCalculator()) {
        self.calculator = calculator
    }

    public func record(
        candidate: LockMissCandidate,
        result: LockExecutionResult,
        existing: LockMissAggregateData,
        now: Date = Date()
    ) -> RecordingOutput {
        guard case let .candidate(event) = candidate,
              result == .success,
              !existing.confirmedIDs.contains(event.id.uuidString) else {
            return RecordingOutput.from(existing: existing, now: now, calculator: calculator)
        }

        var updated = existing
        let candidateDayKey = calculator.dayKey(for: event.occurredAt)
        updated.confirmedIDs.insert(event.id.uuidString)
        updated.dailyCounts[candidateDayKey, default: 0] += 1
        updated.totalCount += 1

        let confirmedRecord = ConfirmedLockMissRecord(
            id: event.id,
            occurredAt: event.occurredAt,
            confirmedAt: now
        )

        return RecordingOutput(
            confirmedRecord: confirmedRecord,
            dailyLockMissCount: .init(value: updated.dailyCounts[calculator.dayKey(for: now), default: 0]),
            totalLockMissCount: .init(value: updated.totalCount),
            updatedData: updated
        )
    }
}
