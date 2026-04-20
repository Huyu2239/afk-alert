import Foundation

public struct ConsentSnapshot: Sendable, Equatable {
    public let consentState: ConsentState
    public let cameraPermissionState: CameraPermissionState

    public init(consentState: ConsentState, cameraPermissionState: CameraPermissionState) {
        self.consentState = consentState
        self.cameraPermissionState = cameraPermissionState
    }
}
