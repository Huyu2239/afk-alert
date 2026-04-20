import Foundation

public protocol SettingsStore {
    func load() -> RuntimeSettings?
    func save(_ settings: RuntimeSettings) throws
}
