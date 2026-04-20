import Foundation

public protocol FaceDetectionCameraSessionManaging {
    func startSession() throws -> any FaceDetectionCameraSession
}
