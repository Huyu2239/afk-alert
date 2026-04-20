import Foundation

public enum CameraPermissionStatus: String, Sendable, Equatable {
    case notDetermined
    case authorized
    case denied
}

public protocol CameraPermissionService {
    func authorizationStatus() -> CameraPermissionStatus?
    func requestAccess() async -> Bool
}

#if canImport(AVFoundation)
import AVFoundation

public struct SystemCameraPermissionService: CameraPermissionService {
    public init() {}

    public func authorizationStatus() -> CameraPermissionStatus? {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return .authorized
        case .notDetermined:
            return .notDetermined
        case .denied, .restricted:
            return .denied
        @unknown default:
            return nil
        }
    }

    public func requestAccess() async -> Bool {
        await withCheckedContinuation { continuation in
            AVCaptureDevice.requestAccess(for: .video) { granted in
                continuation.resume(returning: granted)
            }
        }
    }
}
#endif
