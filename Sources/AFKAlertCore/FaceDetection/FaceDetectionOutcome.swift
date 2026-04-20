import Foundation

public enum FaceDetectionOutcome: String, Sendable, Equatable {
    case facePresent
    case faceAbsent
    case indeterminate
}
