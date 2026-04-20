import Foundation

public protocol ConsentStore {
    func load() -> ConsentState?
    func save(_ consentState: ConsentState) throws
}
