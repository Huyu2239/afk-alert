import Foundation

public final class LockExecutionCoordinator {
    private let commandRunner: ScreenLockCommandRunning
    private let resultMapper: LockExecutionResultMapper

    public init(
        commandRunner: ScreenLockCommandRunning,
        resultMapper: LockExecutionResultMapper = LockExecutionResultMapper()
    ) {
        self.commandRunner = commandRunner
        self.resultMapper = resultMapper
    }

    public func execute(_ lockRequired: LockRequired) -> LockExecutionResult {
        guard lockRequired == .required else {
            return .notExecuted
        }

        do {
            let context = try commandRunner.run()
            return resultMapper.map(context)
        } catch {
            return .failure
        }
    }
}
