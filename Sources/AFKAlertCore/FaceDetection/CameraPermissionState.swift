import Foundation

public enum CameraPermissionState: String, Sendable, Equatable {
    case undetermined
    case authorized
    case denied
}
