import Foundation
import AFKAlertCore

struct MonitoringPipelineResult {
    let faceDetectionResult: FaceDetectionResult
    let decisionSnapshot: DecisionSnapshot
    let lockExecutionResult: LockExecutionResult
    let recordingOutput: RecordingOutput
}

final class MonitoringPipeline: @unchecked Sendable {
    private let queue = DispatchQueue(label: "AFKAlert.monitoring.pipeline")
    private let processingStateLock = NSLock()
    private let faceDetectionCoordinator: FaceDetectionCoordinator
    private let lockDecisionEngine: LockDecisionEngine
    private let lockExecutionCoordinator: LockExecutionCoordinator
    private let lockMissRecordingService: LockMissRecordingService
    private let lockMissRepository: LockMissRepository
    private let sessionLockStateProvider: () -> SessionLockState

    private var isProcessing = false

    init(
        faceDetectionCoordinator: FaceDetectionCoordinator,
        lockDecisionEngine: LockDecisionEngine,
        lockExecutionCoordinator: LockExecutionCoordinator,
        lockMissRecordingService: LockMissRecordingService,
        lockMissRepository: LockMissRepository,
        sessionLockStateProvider: @escaping () -> SessionLockState
    ) {
        self.faceDetectionCoordinator = faceDetectionCoordinator
        self.lockDecisionEngine = lockDecisionEngine
        self.lockExecutionCoordinator = lockExecutionCoordinator
        self.lockMissRecordingService = lockMissRecordingService
        self.lockMissRepository = lockMissRepository
        self.sessionLockStateProvider = sessionLockStateProvider
    }

    @discardableResult
    func processIfNeeded(
        request: FaceDetectionRequest,
        consentSnapshot: ConsentSnapshot,
        settings: RuntimeSettings,
        completion: @escaping @MainActor (MonitoringPipelineResult) -> Void
    ) -> Bool {
        guard beginProcessing() else {
            return false
        }

        queue.async { [weak self] in
            guard let self else {
                return
            }
            defer { self.endProcessing() }

            let faceDetectionResult = self.faceDetectionCoordinator.evaluate(
                request: request,
                consentState: consentSnapshot.consentState,
                cameraPermissionState: consentSnapshot.cameraPermissionState,
                detectionWindow: settings.detectionWindow.seconds,
                now: Date()
            )

            let decisionSnapshot = self.lockDecisionEngine.evaluate(
                idleState: .idle,
                faceDetectionResult: faceDetectionResult,
                sessionLockState: self.sessionLockStateProvider()
            )

            let lockExecutionResult = self.lockExecutionCoordinator.execute(decisionSnapshot.lockRequired)

            let existingData = self.lockMissRepository.load()
            let recordingOutput = self.lockMissRecordingService.record(
                candidate: decisionSnapshot.lockMissCandidate,
                result: lockExecutionResult,
                existing: existingData,
                now: Date()
            )

            let finalRecordingOutput: RecordingOutput
            if recordingOutput.updatedData != existingData {
                do {
                    try self.lockMissRepository.save(recordingOutput.updatedData)
                    finalRecordingOutput = recordingOutput
                } catch {
                    finalRecordingOutput = RecordingOutput.from(existing: existingData, now: Date())
                }
            } else {
                finalRecordingOutput = recordingOutput
            }

            DispatchQueue.main.async {
                completion(
                    .init(
                        faceDetectionResult: faceDetectionResult,
                        decisionSnapshot: decisionSnapshot,
                        lockExecutionResult: lockExecutionResult,
                        recordingOutput: finalRecordingOutput
                    )
                )
            }
        }

        return true
    }

    private func beginProcessing() -> Bool {
        processingStateLock.lock()
        defer { processingStateLock.unlock() }

        guard !isProcessing else {
            return false
        }

        isProcessing = true
        return true
    }

    private func endProcessing() {
        processingStateLock.lock()
        isProcessing = false
        processingStateLock.unlock()
    }
}
