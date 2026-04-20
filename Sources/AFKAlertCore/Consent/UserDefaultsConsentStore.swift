import Foundation

public final class UserDefaultsConsentStore: ConsentStore {
    private let defaults: UserDefaults
    private let storageKey: String

    public init(
        suiteName: String? = nil,
        storageKey: String = "AFKAlert.ConsentState"
    ) {
        self.defaults = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        self.storageKey = storageKey
    }

    public func load() -> ConsentState? {
        guard let rawValue = defaults.string(forKey: storageKey) else {
            return nil
        }
        return ConsentState(rawValue: rawValue)
    }

    public func save(_ consentState: ConsentState) throws {
        switch consentState {
        case .undetermined:
            defaults.removeObject(forKey: storageKey)
        case .accepted, .declined:
            defaults.set(consentState.rawValue, forKey: storageKey)
        }
    }
}
