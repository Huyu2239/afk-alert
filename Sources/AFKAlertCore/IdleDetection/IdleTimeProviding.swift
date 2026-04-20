import Foundation

public protocol IdleTimeProviding {
    func fetchIdleSeconds() -> TimeInterval?
}
