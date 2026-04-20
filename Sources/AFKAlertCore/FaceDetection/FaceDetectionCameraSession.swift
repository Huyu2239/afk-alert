import Foundation

public protocol FaceDetectionCameraSession: AnyObject {
    func nextFrame(remainingWindow: TimeInterval) throws -> (any FaceDetectionFrame)?
    func stop()
}
