import Foundation

public final class UserDefaultsLockMissRepository: LockMissRepository {
    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private var cachedData = LockMissAggregateData()

    public init(
        suiteName: String? = nil,
        storageKey: String = "AFKAlert.LockMissAggregateData"
    ) {
        self.defaults = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        self.storageKey = storageKey
        self.encoder = JSONEncoder()
        self.decoder = JSONDecoder()
    }

    public func load() -> LockMissAggregateData {
        guard let data = defaults.data(forKey: storageKey) else {
            return cachedData
        }

        do {
            let snapshot = try decoder.decode(LockMissAggregateData.self, from: data)
            cachedData = snapshot
            return snapshot
        } catch {
            return cachedData
        }
    }

    public func save(_ data: LockMissAggregateData) throws {
        let encoded = try encoder.encode(data)
        defaults.set(encoded, forKey: storageKey)
        cachedData = data
    }
}
