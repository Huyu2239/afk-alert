import Foundation

public struct LaunchContext: Sendable, Equatable {
    public let isFirstLaunch: Bool

    public init(isFirstLaunch: Bool) {
        self.isFirstLaunch = isFirstLaunch
    }
}
