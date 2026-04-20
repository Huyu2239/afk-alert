import Foundation

public protocol ScreenLockCommandRunning {
    func run() throws -> LockCommandContext
}
