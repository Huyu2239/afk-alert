import AppKit
import Foundation
import AFKAlertCore

struct SystemConsentDialogPresenter: ConsentDialogPresenting {
    func presentConsent(launchContext: LaunchContext) async throws -> ConsentState {
        await MainActor.run {
            NSApp.activate(ignoringOtherApps: true)

            let alert = NSAlert()
            alert.alertStyle = .informational
            alert.messageText = launchContext.isFirstLaunch
                ? "AFK Alert needs your consent"
                : "AFK Alert consent check"
            alert.informativeText = """
            AFK Alert uses the camera only to detect whether a face is present.
            Images are not saved and nothing is sent externally.
            """
            alert.addButton(withTitle: "Agree")
            alert.addButton(withTitle: "Decline")

            let response = alert.runModal()
            return response == .alertFirstButtonReturn ? .accepted : .declined
        }
    }
}
