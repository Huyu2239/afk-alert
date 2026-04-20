import Foundation

public struct LockExecutionResultMapper {
    public init() {}

    public func map(_ context: LockCommandContext) -> LockExecutionResult {
        context.terminationStatus == 0 ? .success : .failure
    }
}
