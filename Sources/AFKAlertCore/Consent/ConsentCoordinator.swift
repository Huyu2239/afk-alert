import Foundation

public final class ConsentCoordinator: @unchecked Sendable {
    private let consentStore: ConsentStore
    private let consentDialogPresenter: ConsentDialogPresenting
    private let cameraPermissionService: CameraPermissionService

    public init(
        consentStore: ConsentStore,
        consentDialogPresenter: ConsentDialogPresenting,
        cameraPermissionService: CameraPermissionService
    ) {
        self.consentStore = consentStore
        self.consentDialogPresenter = consentDialogPresenter
        self.cameraPermissionService = cameraPermissionService
    }

    public func resolveConsent(launchContext: LaunchContext) async -> ConsentSnapshot {
        guard let storedConsent = consentStore.load() else {
            return await resolveByPresentingConsent(launchContext: launchContext)
        }

        switch storedConsent {
        case .accepted:
            return await resolveCameraPermission(consentState: .accepted)
        case .declined:
            return .init(consentState: .declined, cameraPermissionState: .undetermined)
        case .undetermined:
            return await resolveByPresentingConsent(launchContext: launchContext)
        }
    }

    private func resolveByPresentingConsent(launchContext: LaunchContext) async -> ConsentSnapshot {
        do {
            let consentState = try await consentDialogPresenter.presentConsent(launchContext: launchContext)

            switch consentState {
            case .accepted:
                do {
                    try consentStore.save(.accepted)
                } catch {
                    return .init(consentState: .undetermined, cameraPermissionState: .undetermined)
                }
                return await resolveCameraPermission(consentState: .accepted)
            case .declined:
                do {
                    try consentStore.save(.declined)
                } catch {
                    return .init(consentState: .undetermined, cameraPermissionState: .undetermined)
                }
                return .init(consentState: .declined, cameraPermissionState: .undetermined)
            case .undetermined:
                return .init(consentState: .undetermined, cameraPermissionState: .undetermined)
            }
        } catch {
            return .init(consentState: .undetermined, cameraPermissionState: .undetermined)
        }
    }

    private func resolveCameraPermission(consentState: ConsentState) async -> ConsentSnapshot {
        guard let status = cameraPermissionService.authorizationStatus() else {
            return .init(consentState: consentState, cameraPermissionState: .undetermined)
        }

        switch status {
        case .authorized:
            return .init(consentState: consentState, cameraPermissionState: .authorized)
        case .denied:
            return .init(consentState: consentState, cameraPermissionState: .denied)
        case .notDetermined:
            let granted = await cameraPermissionService.requestAccess()
            return .init(
                consentState: consentState,
                cameraPermissionState: granted ? .authorized : .denied
            )
        }
    }
}
