import Foundation

public protocol ConsentDialogPresenting {
    func presentConsent(launchContext: LaunchContext) async throws -> ConsentState
}
