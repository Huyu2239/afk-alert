import Foundation

public final class FaceDetectionCoordinator {
    private let cameraSessionManager: FaceDetectionCameraSessionManaging
    private let faceDetector: FaceFrameDetecting

    public init(
        cameraSessionManager: FaceDetectionCameraSessionManaging,
        faceDetector: FaceFrameDetecting
    ) {
        self.cameraSessionManager = cameraSessionManager
        self.faceDetector = faceDetector
    }

    public func evaluate(
        request: FaceDetectionRequest,
        consentState: ConsentState,
        cameraPermissionState: CameraPermissionState,
        detectionWindow: TimeInterval,
        now: Date = Date()
    ) -> FaceDetectionResult {
        guard consentState == .accepted else {
            return makeResult(for: request, completedAt: now, outcome: .indeterminate)
        }

        guard cameraPermissionState == .authorized else {
            return makeResult(for: request, completedAt: now, outcome: .indeterminate)
        }

        guard detectionWindow > 0 else {
            return makeResult(for: request, completedAt: now, outcome: .indeterminate)
        }

        do {
            let session = try cameraSessionManager.startSession()
            defer { session.stop() }

            let deadline = DispatchTime.now().uptimeNanoseconds + UInt64(detectionWindow * 1_000_000_000)

            while true {
                let nowUptime = DispatchTime.now().uptimeNanoseconds
                guard deadline > nowUptime else {
                    break
                }

                let remainingWindow = TimeInterval(deadline - nowUptime) / 1_000_000_000
                guard let frame = try session.nextFrame(remainingWindow: remainingWindow) else {
                    break
                }

                if try faceDetector.detectFace(in: frame) {
                    return makeResult(for: request, completedAt: now, outcome: .facePresent)
                }
            }

            return makeResult(for: request, completedAt: now, outcome: .faceAbsent)
        } catch {
            return makeResult(for: request, completedAt: now, outcome: .indeterminate)
        }
    }

    private func makeResult(
        for request: FaceDetectionRequest,
        completedAt: Date,
        outcome: FaceDetectionOutcome
    ) -> FaceDetectionResult {
        .init(requestID: request.requestID, completedAt: completedAt, outcome: outcome)
    }
}
