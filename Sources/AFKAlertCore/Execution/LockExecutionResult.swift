import Foundation

public enum LockExecutionResult: String, Sendable, Equatable {
    case success
    case failure
    case notExecuted
}
