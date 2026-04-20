import Foundation
import AFKAlertCore

#if canImport(AVFoundation) && canImport(Vision)
import AVFoundation
import Vision

enum SystemFaceDetectionError: Error {
    case noVideoDevice
    case cannotAddInput
    case cannotAddOutput
    case unexpectedFrameType
    case missingImageBuffer
}

final class SampleBufferFaceDetectionFrame: FaceDetectionFrame, @unchecked Sendable {
    let sampleBuffer: CMSampleBuffer

    init(sampleBuffer: CMSampleBuffer) {
        self.sampleBuffer = sampleBuffer
    }
}

final class VisionFaceDetector: FaceFrameDetecting {
    func detectFace(in frame: any FaceDetectionFrame) throws -> Bool {
        guard let frame = frame as? SampleBufferFaceDetectionFrame else {
            throw SystemFaceDetectionError.unexpectedFrameType
        }

        guard let imageBuffer = CMSampleBufferGetImageBuffer(frame.sampleBuffer) else {
            throw SystemFaceDetectionError.missingImageBuffer
        }

        let request = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: imageBuffer, orientation: .up, options: [:])
        try handler.perform([request])

        let observations = request.results ?? []
        return !observations.isEmpty
    }
}

final class SystemCameraSessionManager: FaceDetectionCameraSessionManaging {
    func startSession() throws -> any FaceDetectionCameraSession {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
            ?? AVCaptureDevice.default(for: .video) else {
            throw SystemFaceDetectionError.noVideoDevice
        }

        let captureSession = AVCaptureSession()
        captureSession.beginConfiguration()
        captureSession.sessionPreset = .medium

        let input = try AVCaptureDeviceInput(device: device)
        guard captureSession.canAddInput(input) else {
            throw SystemFaceDetectionError.cannotAddInput
        }
        captureSession.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)
        ]

        guard captureSession.canAddOutput(output) else {
            throw SystemFaceDetectionError.cannotAddOutput
        }
        captureSession.addOutput(output)
        captureSession.commitConfiguration()

        let session = SystemCameraSession(captureSession: captureSession, output: output)
        let delegate = VideoDataOutputDelegate(session: session)
        session.setDelegate(delegate)

        let queue = DispatchQueue(label: "AFKAlert.camera.capture")
        output.setSampleBufferDelegate(delegate, queue: queue)
        captureSession.startRunning()
        return session
    }
}

final class SystemCameraSession: FaceDetectionCameraSession {
    private let captureSession: AVCaptureSession
    private let output: AVCaptureVideoDataOutput
    private let stateLock = NSLock()
    private let frameSemaphore = DispatchSemaphore(value: 0)

    private var latestFrame: SampleBufferFaceDetectionFrame?
    private var isStopped = false
    private var delegate: VideoDataOutputDelegate?

    init(captureSession: AVCaptureSession, output: AVCaptureVideoDataOutput) {
        self.captureSession = captureSession
        self.output = output
    }

    func setDelegate(_ delegate: VideoDataOutputDelegate) {
        self.delegate = delegate
    }

    func nextFrame(remainingWindow: TimeInterval) throws -> (any FaceDetectionFrame)? {
        guard remainingWindow > 0 else {
            return nil
        }

        if let frame = takeLatestFrameIfAvailable() {
            return frame
        }

        let waitResult = frameSemaphore.wait(timeout: .now() + remainingWindow)
        guard waitResult == .success else {
            return nil
        }

        return takeLatestFrameIfAvailable()
    }

    func stop() {
        stateLock.lock()
        isStopped = true
        latestFrame = nil
        stateLock.unlock()

        output.setSampleBufferDelegate(nil, queue: nil)
        if captureSession.isRunning {
            captureSession.stopRunning()
        }
    }

    fileprivate func enqueue(sampleBuffer: CMSampleBuffer) {
        stateLock.lock()
        defer { stateLock.unlock() }

        guard !isStopped else {
            return
        }

        latestFrame = SampleBufferFaceDetectionFrame(sampleBuffer: sampleBuffer)
        frameSemaphore.signal()
    }

    private func takeLatestFrameIfAvailable() -> SampleBufferFaceDetectionFrame? {
        stateLock.lock()
        defer { stateLock.unlock() }

        let frame = latestFrame
        latestFrame = nil
        return frame
    }
}

final class VideoDataOutputDelegate: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    private weak var session: SystemCameraSession?

    init(session: SystemCameraSession) {
        self.session = session
    }

    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        session?.enqueue(sampleBuffer: sampleBuffer)
    }
}
#else
enum SystemFaceDetectionError: Error {
    case unsupportedPlatform
}

final class VisionFaceDetector: FaceFrameDetecting {
    func detectFace(in frame: any FaceDetectionFrame) throws -> Bool {
        throw SystemFaceDetectionError.unsupportedPlatform
    }
}

final class SystemCameraSessionManager: FaceDetectionCameraSessionManaging {
    func startSession() throws -> any FaceDetectionCameraSession {
        throw SystemFaceDetectionError.unsupportedPlatform
    }
}
#endif
