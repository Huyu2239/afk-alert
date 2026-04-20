import Foundation
import AFKAlertCore

final class SessionLockStateMonitor: @unchecked Sendable {
    private let center = DistributedNotificationCenter.default()
    private let stateLock = NSLock()
    private var observerTokens: [NSObjectProtocol] = []
    private var current: SessionLockState = .unlocked

    var onChange: ((SessionLockState) -> Void)?

    var currentState: SessionLockState {
        stateLock.lock()
        defer { stateLock.unlock() }
        return current
    }

    func start() {
        guard observerTokens.isEmpty else {
            return
        }

        observerTokens.append(
            center.addObserver(
                forName: Notification.Name("com.apple.screenIsLocked"),
                object: nil,
                queue: nil
            ) { [weak self] _ in
                self?.update(.locked)
            }
        )

        observerTokens.append(
            center.addObserver(
                forName: Notification.Name("com.apple.screenIsUnlocked"),
                object: nil,
                queue: nil
            ) { [weak self] _ in
                self?.update(.unlocked)
            }
        )
    }

    func stop() {
        for token in observerTokens {
            center.removeObserver(token)
        }
        observerTokens.removeAll()
    }

    private func update(_ state: SessionLockState) {
        stateLock.lock()
        current = state
        stateLock.unlock()
        onChange?(state)
    }
}
