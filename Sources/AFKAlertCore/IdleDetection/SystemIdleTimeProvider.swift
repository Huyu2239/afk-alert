import Foundation

#if os(macOS)
import CoreGraphics
#endif

public struct SystemIdleTimeProvider: IdleTimeProviding {
    public init() {}

    public func fetchIdleSeconds() -> TimeInterval? {
        #if os(macOS)
        let seconds = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .null)
        guard seconds >= 0 else {
            return nil
        }
        return seconds
        #else
        return nil
        #endif
    }
}
