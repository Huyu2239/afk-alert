import Foundation

public protocol FaceFrameDetecting {
    func detectFace(in frame: any FaceDetectionFrame) throws -> Bool
}
