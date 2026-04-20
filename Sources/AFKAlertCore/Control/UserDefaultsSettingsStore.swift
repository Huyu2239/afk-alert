import Foundation

public final class UserDefaultsSettingsStore: SettingsStore {
    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(
        suiteName: String? = nil,
        storageKey: String = "AFKAlert.RuntimeSettings"
    ) {
        self.defaults = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        self.storageKey = storageKey
        self.encoder = JSONEncoder()
        self.decoder = JSONDecoder()
    }

    public func load() -> RuntimeSettings? {
        guard let data = defaults.data(forKey: storageKey) else {
            return nil
        }

        return try? decoder.decode(RuntimeSettings.self, from: data)
    }

    public func save(_ settings: RuntimeSettings) throws {
        let encoded = try encoder.encode(settings)
        defaults.set(encoded, forKey: storageKey)
    }
}
