import Foundation

public struct FeedbackContentBuilder {
    public init() {}

    public func build(
        daily: DailyLockMissCount,
        total: TotalLockMissCount?
    ) -> FeedbackContent? {
        guard daily.value >= 0 else {
            return nil
        }

        let message: String
        if let total, total.value >= 0 {
            message = "今日は\(daily.value)回ロックせずに離席しました。累計は\(total.value)回です。"
        } else {
            message = "今日は\(daily.value)回ロックせずに離席しました。"
        }

        return .init(
            title: "AFK Alert",
            message: message,
            accessibilityLabel: message
        )
    }
}
