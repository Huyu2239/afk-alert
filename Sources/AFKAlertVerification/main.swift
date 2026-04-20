import Foundation
import Darwin
import AFKAlertCore

@main
struct AFKAlertVerification {
    static func main() async {
        do {
            try await run()
            print("AFKAlertVerification passed")
        } catch {
            let message = "AFKAlertVerification failed: \(error)\n"
            FileHandle.standardError.write(Data(message.utf8))
            exit(1)
        }
    }

    static func run() async throws {
        try verifyIdleBelowThresholdIsActive()
        try verifyIdleAtOrAboveThresholdIsIdle()
        try verifyRequestEmitsOnlyOnActiveToIdleTransition()
        try verifyMonitoringDisabledSuppressesRequest()
        try verifyNilProviderKeepsActive()
        try verifyIdleUnlockedFaceAbsentRequiresLock()
        try verifyIdleLockedFaceAbsentDoesNotRequireLock()
        try verifyIdleUnlockedFacePresentDoesNotRequireLock()
        try verifyIdleUnlockedIndeterminateDoesNotRequireLock()
        try verifyActiveAnyDoesNotRequireLock()
        try verifyMissingSessionLockStateDoesNotRequireLock()
        try verifyCandidateKeepsInputIdentity()
        try verifyNotRequiredDoesNotRunCommand()
        try verifyDefaultLockFallbackUsesLockShortcut()
        try verifyScreenLockRunnerRequiresAvailableProbePath()
        try verifyScreenLockRunnerFallsBackToAvailableCommand()
        try verifyScreenLockRunnerFallsBackAfterNonZeroExit()
        try verifyRequiredWithZeroExitIsSuccess()
        try verifyRequiredWithNonZeroExitIsFailure()
        try verifyRequiredWithThrowIsFailure()
        try verifyCandidateSuccessIncrementsCounts()
        try verifyCandidateFailureDoesNotIncrement()
        try verifyCandidateNotExecutedDoesNotIncrement()
        try verifyNoneCandidateDoesNotIncrement()
        try verifyDuplicateCandidateDoesNotIncrement()
        try verifyCandidateDayKeyUsesLocalDate()
        try verifyRepositoryRoundTripPreservesSnapshot()
        try verifyDailyOnlyGeneratesFeedbackContent()
        try verifyFeedbackContentWithTotalIncludesSummary()
        try verifyNegativeDailyCountDoesNotRender()
        try verifyCoordinatorPassesFeedbackContentToSurface()
        try verifyIdleThresholdUpdateAffectsOnlyIdleThreshold()
        try verifyDetectionWindowUpdateAffectsOnlyDetectionWindow()
        try verifyMonitoringToggleAffectsOnlyMonitoringEnabled()
        try verifyInvalidSettingsAreIgnored()
        try verifySameValueUpdateIsNoOp()
        try verifyQuitAppEmitsOnlyExitCommand()
        try verifySettingsStoreRoundTripPreservesSettings()
        try await verifyInitialConsentFlowFromEmptyStore()
        try await verifyAcceptedConsentSkipsDialog()
        try await verifyDeclinedConsentPersistsDeclined()
        try await verifyNotDeterminedRequestsAccessOnlyOnce()
        try await verifyConsentDialogFailureIsUndetermined()
        try await verifyPermissionQueryFailureIsUndetermined()
        try verifyConsentStoreRoundTripPreservesConsent()
        try verifyConsentGateReturnsIndeterminate()
        try verifyPermissionGateReturnsIndeterminate()
        try verifyFacePresentProducesPresentOutcome()
        try verifyFaceAbsentProducesAbsentOutcome()
        try verifySessionStartFailureReturnsIndeterminate()
        try verifyDetectorFailureReturnsIndeterminate()
        try verifyResultKeepsRequestIDAndStopsSession()
    }

    private static func verifyIdleBelowThresholdIsActive() throws {
        let provider = StubIdleTimeProvider(idleSeconds: 10)
        let coordinator = IdleDetectionCoordinator(idleTimeProvider: provider, requestIDGenerator: ConstantRequestIDGenerator())

        let snapshot = coordinator.evaluate(now: Date(timeIntervalSince1970: 1_000), idleThreshold: 15, monitoringEnabled: true)

        try verify(snapshot.idleState == .active, "idleSeconds < threshold should be active")
        try verify(snapshot.faceDetectionRequest == nil, "idleSeconds < threshold should not emit a request")
    }

    private static func verifyIdleAtOrAboveThresholdIsIdle() throws {
        let provider = StubIdleTimeProvider(idleSeconds: 15)
        let coordinator = IdleDetectionCoordinator(idleTimeProvider: provider, requestIDGenerator: ConstantRequestIDGenerator())

        let snapshot = coordinator.evaluate(now: Date(timeIntervalSince1970: 1_100), idleThreshold: 15, monitoringEnabled: true)

        try verify(snapshot.idleState == .idle, "idleSeconds >= threshold should be idle")
        try verify(snapshot.faceDetectionRequest != nil, "idleSeconds >= threshold should emit a request on transition")
    }

    private static func verifyRequestEmitsOnlyOnActiveToIdleTransition() throws {
        let provider = SequencedIdleTimeProvider(values: [20, 20, 5, 25])
        let requestIDs = SequencedRequestIDGenerator(ids: [
            UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
        ])
        let coordinator = IdleDetectionCoordinator(idleTimeProvider: provider, requestIDGenerator: requestIDs)

        let first = coordinator.evaluate(now: Date(timeIntervalSince1970: 2_000), idleThreshold: 15, monitoringEnabled: true)
        let second = coordinator.evaluate(now: Date(timeIntervalSince1970: 2_001), idleThreshold: 15, monitoringEnabled: true)
        let third = coordinator.evaluate(now: Date(timeIntervalSince1970: 2_002), idleThreshold: 15, monitoringEnabled: true)
        let fourth = coordinator.evaluate(now: Date(timeIntervalSince1970: 2_003), idleThreshold: 15, monitoringEnabled: true)

        try verify(first.faceDetectionRequest?.requestID == UUID(uuidString: "11111111-1111-1111-1111-111111111111"), "first active->idle transition should emit request")
        try verify(second.faceDetectionRequest == nil, "repeated idle should not emit request")
        try verify(third.idleState == .active, "active evaluation should return active")
        try verify(third.faceDetectionRequest == nil, "active evaluation should not emit request")
        try verify(fourth.faceDetectionRequest?.requestID == UUID(uuidString: "22222222-2222-2222-2222-222222222222"), "second active->idle transition should emit again")
    }

    private static func verifyMonitoringDisabledSuppressesRequest() throws {
        let provider = StubIdleTimeProvider(idleSeconds: 999)
        let coordinator = IdleDetectionCoordinator(idleTimeProvider: provider, requestIDGenerator: ConstantRequestIDGenerator())

        let snapshot = coordinator.evaluate(now: Date(timeIntervalSince1970: 3_000), idleThreshold: 15, monitoringEnabled: false)

        try verify(snapshot.idleState == .active, "monitoring disabled should force active")
        try verify(snapshot.faceDetectionRequest == nil, "monitoring disabled should not emit request")
        try verify(provider.callCount == 0, "monitoring disabled should not consult provider")
    }

    private static func verifyNilProviderKeepsActive() throws {
        let provider = StubIdleTimeProvider(idleSeconds: nil)
        let coordinator = IdleDetectionCoordinator(idleTimeProvider: provider, requestIDGenerator: ConstantRequestIDGenerator())

        let snapshot = coordinator.evaluate(now: Date(timeIntervalSince1970: 4_000), idleThreshold: 15, monitoringEnabled: true)

        try verify(snapshot.idleState == .active, "nil provider should keep active")
        try verify(snapshot.faceDetectionRequest == nil, "nil provider should not emit request")
        try verify(provider.callCount == 1, "nil provider should still be consulted once")
    }

    private static func verifyIdleUnlockedFaceAbsentRequiresLock() throws {
        let engine = LockDecisionEngine()
        let faceResult = makeFaceDetectionResult(
            requestID: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            completedAt: Date(timeIntervalSince1970: 6_400),
            outcome: .faceAbsent
        )

        let snapshot = engine.evaluate(
            idleState: .idle,
            faceDetectionResult: faceResult,
            sessionLockState: .unlocked
        )

        try verify(snapshot.lockRequired == .required, "idle + unlocked + faceAbsent should require lock")
        try verify(snapshot.lockMissCandidate == .candidate(.init(
            id: faceResult.requestID,
            occurredAt: faceResult.completedAt
        )), "idle + unlocked + faceAbsent should create a candidate")
    }

    private static func verifyIdleLockedFaceAbsentDoesNotRequireLock() throws {
        let engine = LockDecisionEngine()
        let snapshot = engine.evaluate(
            idleState: .idle,
            faceDetectionResult: makeFaceDetectionResult(outcome: .faceAbsent),
            sessionLockState: .locked
        )

        try verify(snapshot.lockRequired == .notRequired, "locked session should not require lock")
        try verify(snapshot.lockMissCandidate == .none, "locked session should not create a candidate")
    }

    private static func verifyIdleUnlockedFacePresentDoesNotRequireLock() throws {
        let engine = LockDecisionEngine()
        let snapshot = engine.evaluate(
            idleState: .idle,
            faceDetectionResult: makeFaceDetectionResult(outcome: .facePresent),
            sessionLockState: .unlocked
        )

        try verify(snapshot.lockRequired == .notRequired, "face present should not require lock")
        try verify(snapshot.lockMissCandidate == .none, "face present should not create a candidate")
    }

    private static func verifyIdleUnlockedIndeterminateDoesNotRequireLock() throws {
        let engine = LockDecisionEngine()
        let snapshot = engine.evaluate(
            idleState: .idle,
            faceDetectionResult: makeFaceDetectionResult(outcome: .indeterminate),
            sessionLockState: .unlocked
        )

        try verify(snapshot.lockRequired == .notRequired, "indeterminate face result should not require lock")
        try verify(snapshot.lockMissCandidate == .none, "indeterminate face result should not create a candidate")
    }

    private static func verifyActiveAnyDoesNotRequireLock() throws {
        let engine = LockDecisionEngine()
        let snapshot = engine.evaluate(
            idleState: .active,
            faceDetectionResult: makeFaceDetectionResult(outcome: .faceAbsent),
            sessionLockState: .unlocked
        )

        try verify(snapshot.lockRequired == .notRequired, "active state should not require lock")
        try verify(snapshot.lockMissCandidate == .none, "active state should not create a candidate")
    }

    private static func verifyMissingSessionLockStateDoesNotRequireLock() throws {
        let engine = LockDecisionEngine()
        let snapshot = engine.evaluate(
            idleState: .idle,
            faceDetectionResult: makeFaceDetectionResult(outcome: .faceAbsent),
            sessionLockState: nil
        )

        try verify(snapshot.lockRequired == .notRequired, "missing session lock state should be safe-side not required")
        try verify(snapshot.lockMissCandidate == .none, "missing session lock state should not create a candidate")
    }

    private static func verifyCandidateKeepsInputIdentity() throws {
        let engine = LockDecisionEngine()
        let requestID = UUID(uuidString: "99999999-9999-9999-9999-999999999999")!
        let completedAt = Date(timeIntervalSince1970: 6_500)
        let snapshot = engine.evaluate(
            idleState: .idle,
            faceDetectionResult: makeFaceDetectionResult(
                requestID: requestID,
                completedAt: completedAt,
                outcome: .faceAbsent
            ),
            sessionLockState: .unlocked
        )

        guard case let .candidate(candidate) = snapshot.lockMissCandidate else {
            throw VerificationError("expected candidate")
        }

        try verify(candidate.id == requestID, "candidate should keep requestID")
        try verify(candidate.occurredAt == completedAt, "candidate should keep completedAt")
    }

    private static func verifyNotRequiredDoesNotRunCommand() throws {
        let runner = StubScreenLockCommandRunner(result: .init(startedAt: Date(timeIntervalSince1970: 7_000), terminationStatus: 0))
        let coordinator = LockExecutionCoordinator(commandRunner: runner)

        let result = coordinator.execute(.notRequired)

        try verify(result == .notExecuted, "notRequired should return notExecuted")
        try verify(runner.callCount == 0, "notRequired should not invoke runner")
    }

    private static func verifyDefaultLockFallbackUsesLockShortcut() throws {
        let commands = ScreenLockCommandRunner.defaultCommands

        try verify(commands.count >= 2, "default commands should provide a fallback")
        try verify(commands[1].executablePath == "/usr/bin/osascript", "fallback should use osascript")
        try verify(
            commands[1].arguments == [
                "-e",
                "tell application \"System Events\" to key code 12 using {control down, command down}"
            ],
            "fallback should invoke the Control-Command-Q lock shortcut"
        )
    }

    private static func verifyScreenLockRunnerRequiresAvailableProbePath() throws {
        let primary = ScreenLockCommand(
            executablePath: "/usr/bin/open",
            arguments: ["-a", "/missing/ScreenSaverEngine.app"],
            availabilityProbePath: "/missing/ScreenSaverEngine.app"
        )
        let fallback = ScreenLockCommand(
            executablePath: "/usr/bin/osascript",
            arguments: ["-e", "fallback"]
        )
        let recorder = ScreenLockCommandExecutionRecorder()
        let runner = ScreenLockCommandRunner(
            commands: [primary, fallback],
            executableLookup: { $0 != primary.availabilityProbePath },
            commandExecutor: { command in
                recorder.commands.append(command)
                return .init(startedAt: Date(timeIntervalSince1970: 7_040), terminationStatus: 0)
            }
        )

        let context = try runner.run()

        try verify(recorder.commands == [fallback], "runner should skip commands whose probe path is unavailable")
        try verify(context.terminationStatus == 0, "available fallback should still succeed")
    }

    private static func verifyScreenLockRunnerFallsBackToAvailableCommand() throws {
        let primary = ScreenLockCommand(
            executablePath: "/missing/CGSession",
            arguments: ["-suspend"]
        )
        let fallback = ScreenLockCommand(
            executablePath: "/usr/bin/osascript",
            arguments: ["-e", "fallback"]
        )
        let recorder = ScreenLockCommandExecutionRecorder()
        let runner = ScreenLockCommandRunner(
            commands: [primary, fallback],
            executableLookup: { $0 == fallback.executablePath },
            commandExecutor: { command in
                recorder.commands.append(command)
                return .init(startedAt: Date(timeIntervalSince1970: 7_050), terminationStatus: 0)
            }
        )

        let context = try runner.run()

        try verify(recorder.commands == [fallback], "runner should skip unavailable commands")
        try verify(context.terminationStatus == 0, "fallback zero exit should be returned")
    }

    private static func verifyScreenLockRunnerFallsBackAfterNonZeroExit() throws {
        let primary = ScreenLockCommand(
            executablePath: "/usr/bin/false",
            arguments: []
        )
        let fallback = ScreenLockCommand(
            executablePath: "/usr/bin/osascript",
            arguments: ["-e", "fallback"]
        )
        let recorder = ScreenLockCommandExecutionRecorder()
        let runner = ScreenLockCommandRunner(
            commands: [primary, fallback],
            executableLookup: { _ in true },
            commandExecutor: { command in
                recorder.commands.append(command)
                if command == primary {
                    return .init(startedAt: Date(timeIntervalSince1970: 7_075), terminationStatus: 42)
                }
                return .init(startedAt: Date(timeIntervalSince1970: 7_076), terminationStatus: 0)
            }
        )

        let context = try runner.run()

        try verify(recorder.commands == [primary, fallback], "runner should try fallback after non-zero exit")
        try verify(context.terminationStatus == 0, "successful fallback should win")
    }

    private static func verifyRequiredWithZeroExitIsSuccess() throws {
        let runner = StubScreenLockCommandRunner(result: .init(startedAt: Date(timeIntervalSince1970: 7_100), terminationStatus: 0))
        let coordinator = LockExecutionCoordinator(commandRunner: runner)

        let result = coordinator.execute(.required)

        try verify(result == .success, "zero exit should map to success")
        try verify(runner.callCount == 1, "required should invoke runner once")
    }

    private static func verifyRequiredWithNonZeroExitIsFailure() throws {
        let runner = StubScreenLockCommandRunner(result: .init(startedAt: Date(timeIntervalSince1970: 7_200), terminationStatus: 42))
        let coordinator = LockExecutionCoordinator(commandRunner: runner)

        let result = coordinator.execute(.required)

        try verify(result == .failure, "non-zero exit should map to failure")
        try verify(runner.callCount == 1, "required should invoke runner once")
    }

    private static func verifyRequiredWithThrowIsFailure() throws {
        let runner = ThrowingScreenLockCommandRunner()
        let coordinator = LockExecutionCoordinator(commandRunner: runner)

        let result = coordinator.execute(.required)

        try verify(result == .failure, "throw should map to failure")
        try verify(runner.callCount == 1, "required should invoke runner once even when it throws")
    }

    private static func verifyCandidateSuccessIncrementsCounts() throws {
        let service = LockMissRecordingService()
        let candidate = makeCandidate(
            requestID: UUID(uuidString: "10101010-1010-1010-1010-101010101010")!,
            occurredAt: Date(timeIntervalSince1970: 8_000)
        )

        let output = service.record(
            candidate: candidate,
            result: .success,
            existing: .init(),
            now: candidateDate(now: 8_000)
        )
        let event = try candidateEvent(candidate)

        try verify(output.confirmedRecord != nil, "candidate + success should create a confirmed record")
        try verify(output.dailyLockMissCount.value == 1, "candidate + success should increment daily count")
        try verify(output.totalLockMissCount.value == 1, "candidate + success should increment total count")
        try verify(output.updatedData.confirmedIDs.contains(event.id.uuidString), "candidate + success should store confirmed ID")
    }

    private static func verifyCandidateFailureDoesNotIncrement() throws {
        let service = LockMissRecordingService()
        let candidate = makeCandidate(
            requestID: UUID(uuidString: "20202020-2020-2020-2020-202020202020")!,
            occurredAt: Date(timeIntervalSince1970: 8_100)
        )

        let output = service.record(candidate: candidate, result: .failure, existing: .init())

        try verify(output.confirmedRecord == nil, "candidate + failure should not create a confirmed record")
        try verify(output.dailyLockMissCount.value == 0, "candidate + failure should not increment daily count")
        try verify(output.totalLockMissCount.value == 0, "candidate + failure should not increment total count")
    }

    private static func verifyCandidateNotExecutedDoesNotIncrement() throws {
        let service = LockMissRecordingService()
        let candidate = makeCandidate(
            requestID: UUID(uuidString: "30303030-3030-3030-3030-303030303030")!,
            occurredAt: Date(timeIntervalSince1970: 8_200)
        )

        let output = service.record(candidate: candidate, result: .notExecuted, existing: .init())

        try verify(output.confirmedRecord == nil, "candidate + notExecuted should not create a confirmed record")
        try verify(output.dailyLockMissCount.value == 0, "candidate + notExecuted should not increment daily count")
        try verify(output.totalLockMissCount.value == 0, "candidate + notExecuted should not increment total count")
    }

    private static func verifyNoneCandidateDoesNotIncrement() throws {
        let service = LockMissRecordingService()

        let output = service.record(candidate: .none, result: .success, existing: .init())

        try verify(output.confirmedRecord == nil, "none + success should not create a confirmed record")
        try verify(output.dailyLockMissCount.value == 0, "none + success should not increment daily count")
        try verify(output.totalLockMissCount.value == 0, "none + success should not increment total count")
    }

    private static func verifyDuplicateCandidateDoesNotIncrement() throws {
        let service = LockMissRecordingService()
        let candidate = makeCandidate(
            requestID: UUID(uuidString: "40404040-4040-4040-4040-404040404040")!,
            occurredAt: Date(timeIntervalSince1970: 8_300)
        )
        let first = service.record(candidate: candidate, result: .success, existing: .init(), now: candidateDate(now: 8_300))
        let second = service.record(candidate: candidate, result: .success, existing: first.updatedData, now: candidateDate(now: 8_301))

        try verify(first.totalLockMissCount.value == 1, "first confirmation should increment total count")
        try verify(second.confirmedRecord == nil, "duplicate candidate should not create another record")
        try verify(second.totalLockMissCount.value == 1, "duplicate candidate should not increment total count")
        try verify(second.dailyLockMissCount.value == 1, "duplicate candidate should keep daily count unchanged")
    }

    private static func verifyCandidateDayKeyUsesLocalDate() throws {
        let service = LockMissRecordingService()
        let candidate = makeCandidate(
            requestID: UUID(uuidString: "50505050-5050-5050-5050-505050505050")!,
            occurredAt: Date(timeIntervalSince1970: 8_400)
        )
        let output = service.record(candidate: candidate, result: .success, existing: .init(), now: candidateDate(now: 8_400))
        let calculator = DailyAggregationCalculator()
        let dayKey = calculator.dayKey(for: try candidateEvent(candidate).occurredAt)

        try verify(output.updatedData.dailyCounts[dayKey] == 1, "candidate day key should be based on candidate.occurredAt")
    }

    private static func verifyRepositoryRoundTripPreservesSnapshot() throws {
        let suiteName = "AFKAlert.Step07.\(UUID().uuidString)"
        let repository = UserDefaultsLockMissRepository(suiteName: suiteName)
        let service = LockMissRecordingService()
        let candidate = makeCandidate(
            requestID: UUID(uuidString: "60606060-6060-6060-6060-606060606060")!,
            occurredAt: Date(timeIntervalSince1970: 8_500)
        )
        let output = service.record(candidate: candidate, result: .success, existing: repository.load(), now: candidateDate(now: 8_500))

        try repository.save(output.updatedData)

        let reloaded = UserDefaultsLockMissRepository(suiteName: suiteName).load()
        try verify(reloaded.totalCount == 1, "repository reload should preserve total count")
        let event = try candidateEvent(candidate)
        try verify(reloaded.dailyCounts[DailyAggregationCalculator().dayKey(for: event.occurredAt)] == 1, "repository reload should preserve daily count")
        try verify(reloaded.confirmedIDs.contains(event.id.uuidString), "repository reload should preserve confirmed IDs")
    }

    private static func verifyDailyOnlyGeneratesFeedbackContent() throws {
        let builder = FeedbackContentBuilder()
        let content = builder.build(daily: .init(value: 3), total: nil)

        try verify(content?.title == "AFK Alert", "daily only content should use the app title")
        try verify(content?.message == "今日は3回ロックせずに離席しました。", "daily only content should omit total")
        try verify(content?.accessibilityLabel == content?.message, "accessibility label should match message")
    }

    private static func verifyFeedbackContentWithTotalIncludesSummary() throws {
        let builder = FeedbackContentBuilder()
        let content = builder.build(daily: .init(value: 2), total: .init(value: 10))

        try verify(content?.message == "今日は2回ロックせずに離席しました。累計は10回です。", "content should include total summary when available")
    }

    private static func verifyNegativeDailyCountDoesNotRender() throws {
        let surface = RecordingFeedbackSurface()
        let coordinator = FeedbackPresentationCoordinator(surfaces: [surface])

        coordinator.present(daily: .init(value: -1), total: .init(value: 10))

        try verify(surface.renderCount == 0, "negative daily count should not render")
        try verify(surface.lastContent == nil, "negative daily count should not produce content")
    }

    private static func verifyCoordinatorPassesFeedbackContentToSurface() throws {
        let surface = RecordingFeedbackSurface()
        let coordinator = FeedbackPresentationCoordinator(surfaces: [surface])

        coordinator.present(daily: .init(value: 4), total: .init(value: 12))

        try verify(surface.renderCount == 1, "surface should receive one render call")
        try verify(surface.lastContent?.message == "今日は4回ロックせずに離席しました。累計は12回です。", "surface should receive generated content")
    }

    private static func verifyIdleThresholdUpdateAffectsOnlyIdleThreshold() throws {
        let store = InMemorySettingsStore(settings: nil)
        let publisher = RecordingControlStatePublisher()
        let exitEmitter = RecordingAppExitCommandEmitter()
        let controller = makeMenuBarController(
            store: store,
            publisher: publisher,
            exitEmitter: exitEmitter,
            defaultMonitoringEnabled: false
        )

        controller.handle(.changeIdleThreshold(20))

        let updated = try requireSettings(from: store)
        try verify(updated.idleThreshold.seconds == 20, "idle threshold should update")
        try verify(updated.detectionWindow.seconds == 15, "detection window should remain unchanged")
        try verify(updated.monitoringEnabled == false, "monitoring should come from configuration")
        try verify(publisher.publishCount == 1, "changed threshold should publish once")
        try verify(exitEmitter.commands.isEmpty, "threshold change should not emit exit")
    }

    private static func verifyDetectionWindowUpdateAffectsOnlyDetectionWindow() throws {
        let store = InMemorySettingsStore(
            settings: .init(
                idleThreshold: .init(seconds: 18)!,
                detectionWindow: .init(seconds: 15)!,
                monitoringEnabled: true
            )
        )
        let publisher = RecordingControlStatePublisher()
        let exitEmitter = RecordingAppExitCommandEmitter()
        let controller = makeMenuBarController(
            store: store,
            publisher: publisher,
            exitEmitter: exitEmitter,
            defaultMonitoringEnabled: false
        )

        controller.handle(.changeDetectionWindow(25))

        let updated = try requireSettings(from: store)
        try verify(updated.idleThreshold.seconds == 18, "idle threshold should remain unchanged")
        try verify(updated.detectionWindow.seconds == 25, "detection window should update")
        try verify(updated.monitoringEnabled == true, "monitoring should remain unchanged")
        try verify(publisher.publishCount == 1, "changed detection window should publish once")
    }

    private static func verifyMonitoringToggleAffectsOnlyMonitoringEnabled() throws {
        let store = InMemorySettingsStore(settings: nil)
        let publisher = RecordingControlStatePublisher()
        let exitEmitter = RecordingAppExitCommandEmitter()
        let controller = makeMenuBarController(
            store: store,
            publisher: publisher,
            exitEmitter: exitEmitter,
            defaultMonitoringEnabled: false
        )

        controller.handle(.toggleMonitoring(true))

        let updated = try requireSettings(from: store)
        try verify(updated.idleThreshold.seconds == 15, "idle threshold should default to 15")
        try verify(updated.detectionWindow.seconds == 15, "detection window should default to 15")
        try verify(updated.monitoringEnabled == true, "monitoring should update")
        try verify(publisher.publishCount == 1, "monitoring toggle should publish once")
    }

    private static func verifyInvalidSettingsAreIgnored() throws {
        let store = InMemorySettingsStore(
            settings: .init(
                idleThreshold: .init(seconds: 15)!,
                detectionWindow: .init(seconds: 15)!,
                monitoringEnabled: true
            )
        )
        let publisher = RecordingControlStatePublisher()
        let exitEmitter = RecordingAppExitCommandEmitter()
        let controller = makeMenuBarController(
            store: store,
            publisher: publisher,
            exitEmitter: exitEmitter,
            defaultMonitoringEnabled: true
        )

        controller.handle(.changeIdleThreshold(0))
        controller.handle(.changeDetectionWindow(-1))

        let unchanged = try requireSettings(from: store)
        try verify(unchanged.idleThreshold.seconds == 15, "invalid idle threshold should be ignored")
        try verify(unchanged.detectionWindow.seconds == 15, "invalid detection window should be ignored")
        try verify(publisher.publishCount == 0, "invalid settings should not publish")
    }

    private static func verifySameValueUpdateIsNoOp() throws {
        let store = InMemorySettingsStore(
            settings: .init(
                idleThreshold: .init(seconds: 15)!,
                detectionWindow: .init(seconds: 15)!,
                monitoringEnabled: true
            )
        )
        let publisher = RecordingControlStatePublisher()
        let exitEmitter = RecordingAppExitCommandEmitter()
        let controller = makeMenuBarController(
            store: store,
            publisher: publisher,
            exitEmitter: exitEmitter,
            defaultMonitoringEnabled: true
        )

        controller.handle(.changeIdleThreshold(15))
        controller.handle(.toggleMonitoring(true))

        try verify(publisher.publishCount == 0, "same value changes should not publish")
        try verify(store.saveCount == 0, "same value changes should not save")
    }

    private static func verifyQuitAppEmitsOnlyExitCommand() throws {
        let store = InMemorySettingsStore(
            settings: .init(
                idleThreshold: .init(seconds: 15)!,
                detectionWindow: .init(seconds: 15)!,
                monitoringEnabled: true
            )
        )
        let publisher = RecordingControlStatePublisher()
        let exitEmitter = RecordingAppExitCommandEmitter()
        let controller = makeMenuBarController(
            store: store,
            publisher: publisher,
            exitEmitter: exitEmitter,
            defaultMonitoringEnabled: true
        )

        controller.handle(.quitApp)

        try verify(exitEmitter.commands == [.requested], "quit should emit only exit command")
        try verify(publisher.publishCount == 0, "quit should not publish settings")
        try verify(store.saveCount == 0, "quit should not save settings")
    }

    private static func verifySettingsStoreRoundTripPreservesSettings() throws {
        let suiteName = "AFKAlert.Step02.\(UUID().uuidString)"
        let store = UserDefaultsSettingsStore(suiteName: suiteName)
        let settings = RuntimeSettings(
            idleThreshold: .init(seconds: 22)!,
            detectionWindow: .init(seconds: 33)!,
            monitoringEnabled: false
        )

        try store.save(settings)

        let reloaded = UserDefaultsSettingsStore(suiteName: suiteName).load()
        try verify(reloaded == settings, "user defaults store should round-trip runtime settings")
    }

    private static func verifyInitialConsentFlowFromEmptyStore() async throws {
        let store = InMemoryConsentStore(consentState: nil)
        let presenter = RecordingConsentDialogPresenter(result: .accepted)
        let cameraService = StubCameraPermissionService(status: .authorized)
        let coordinator = ConsentCoordinator(
            consentStore: store,
            consentDialogPresenter: presenter,
            cameraPermissionService: cameraService
        )

        let snapshot = await coordinator.resolveConsent(launchContext: .init(isFirstLaunch: true))

        try verify(snapshot.consentState == .accepted, "empty store should enter initial consent flow")
        try verify(snapshot.cameraPermissionState == .authorized, "accepted consent should continue to camera permission")
        try verify(presenter.callCount == 1, "empty store should present consent once")
        try verify(presenter.lastLaunchContext == .init(isFirstLaunch: true), "launch context should be forwarded to presenter")
        try verify(store.saveCount == 1, "accepted consent should be saved once")
        try verify(cameraService.statusCallCount == 1, "accepted consent should query camera permission once")
        try verify(cameraService.requestAccessCallCount == 0, "authorized status should not request access")
    }

    private static func verifyAcceptedConsentSkipsDialog() async throws {
        let store = InMemoryConsentStore(consentState: .accepted)
        let presenter = RecordingConsentDialogPresenter(result: .declined)
        let cameraService = StubCameraPermissionService(status: .authorized)
        let coordinator = ConsentCoordinator(
            consentStore: store,
            consentDialogPresenter: presenter,
            cameraPermissionService: cameraService
        )

        let snapshot = await coordinator.resolveConsent(launchContext: .init(isFirstLaunch: false))

        try verify(snapshot.consentState == .accepted, "stored accepted consent should be reused")
        try verify(snapshot.cameraPermissionState == .authorized, "stored accepted consent should still resolve camera permission")
        try verify(presenter.callCount == 0, "stored accepted consent should skip dialog")
        try verify(cameraService.statusCallCount == 1, "stored accepted consent should query camera permission once")
        try verify(cameraService.requestAccessCallCount == 0, "authorized status should not request access")
    }

    private static func verifyDeclinedConsentPersistsDeclined() async throws {
        let store = InMemoryConsentStore(consentState: nil)
        let presenter = RecordingConsentDialogPresenter(result: .declined)
        let cameraService = StubCameraPermissionService(status: .authorized)
        let coordinator = ConsentCoordinator(
            consentStore: store,
            consentDialogPresenter: presenter,
            cameraPermissionService: cameraService
        )

        let snapshot = await coordinator.resolveConsent(launchContext: .init(isFirstLaunch: true))

        try verify(snapshot.consentState == .declined, "declined consent should remain declined")
        try verify(snapshot.cameraPermissionState == .undetermined, "declined consent should not resolve camera permission")
        try verify(presenter.callCount == 1, "declined consent should be presented once")
        try verify(store.saveCount == 1, "declined consent should be saved once")
        try verify(cameraService.statusCallCount == 0, "declined consent should not query camera permission")
        try verify(cameraService.requestAccessCallCount == 0, "declined consent should not request access")
    }

    private static func verifyNotDeterminedRequestsAccessOnlyOnce() async throws {
        let grantedStore = InMemoryConsentStore(consentState: .accepted)
        let grantedPresenter = RecordingConsentDialogPresenter(result: .accepted)
        let grantedCameraService = StubCameraPermissionService(status: .notDetermined, requestAccessResult: true)
        let grantedCoordinator = ConsentCoordinator(
            consentStore: grantedStore,
            consentDialogPresenter: grantedPresenter,
            cameraPermissionService: grantedCameraService
        )

        let grantedSnapshot = await grantedCoordinator.resolveConsent(launchContext: .init(isFirstLaunch: false))

        try verify(grantedSnapshot.cameraPermissionState == .authorized, "granted requestAccess should map to authorized")
        try verify(grantedPresenter.callCount == 0, "stored accepted consent should skip dialog")
        try verify(grantedCameraService.statusCallCount == 1, "notDetermined should query camera status once")
        try verify(grantedCameraService.requestAccessCallCount == 1, "notDetermined should request access once")

        let deniedStore = InMemoryConsentStore(consentState: .accepted)
        let deniedPresenter = RecordingConsentDialogPresenter(result: .accepted)
        let deniedCameraService = StubCameraPermissionService(status: .notDetermined, requestAccessResult: false)
        let deniedCoordinator = ConsentCoordinator(
            consentStore: deniedStore,
            consentDialogPresenter: deniedPresenter,
            cameraPermissionService: deniedCameraService
        )

        let deniedSnapshot = await deniedCoordinator.resolveConsent(launchContext: .init(isFirstLaunch: false))

        try verify(deniedSnapshot.cameraPermissionState == .denied, "denied requestAccess should map to denied")
        try verify(deniedCameraService.requestAccessCallCount == 1, "notDetermined should request access once even when denied")
    }

    private static func verifyConsentDialogFailureIsUndetermined() async throws {
        let store = InMemoryConsentStore(consentState: nil)
        let presenter = ThrowingConsentDialogPresenter()
        let cameraService = StubCameraPermissionService(status: .authorized)
        let coordinator = ConsentCoordinator(
            consentStore: store,
            consentDialogPresenter: presenter,
            cameraPermissionService: cameraService
        )

        let snapshot = await coordinator.resolveConsent(launchContext: .init(isFirstLaunch: true))

        try verify(snapshot.consentState == .undetermined, "dialog failure should be undetermined")
        try verify(snapshot.cameraPermissionState == .undetermined, "dialog failure should not resolve camera permission")
        try verify(store.saveCount == 0, "dialog failure should not save consent")
        try verify(presenter.callCount == 1, "dialog failure should still call presenter once")
        try verify(cameraService.statusCallCount == 0, "dialog failure should not query camera permission")
    }

    private static func verifyPermissionQueryFailureIsUndetermined() async throws {
        let store = InMemoryConsentStore(consentState: .accepted)
        let presenter = RecordingConsentDialogPresenter(result: .accepted)
        let cameraService = StubCameraPermissionService(status: nil)
        let coordinator = ConsentCoordinator(
            consentStore: store,
            consentDialogPresenter: presenter,
            cameraPermissionService: cameraService
        )

        let snapshot = await coordinator.resolveConsent(launchContext: .init(isFirstLaunch: false))

        try verify(snapshot.consentState == .accepted, "stored accepted consent should remain accepted")
        try verify(snapshot.cameraPermissionState == .undetermined, "camera status failure should be undetermined")
        try verify(cameraService.requestAccessCallCount == 0, "unknown camera status should not request access")
    }

    private static func verifyConsentStoreRoundTripPreservesConsent() throws {
        let suiteName = "AFKAlert.Step01.\(UUID().uuidString)"
        let store = UserDefaultsConsentStore(suiteName: suiteName)

        try store.save(.accepted)
        let acceptedReloaded = UserDefaultsConsentStore(suiteName: suiteName).load()
        try verify(acceptedReloaded == .accepted, "consent store should round-trip accepted")

        try store.save(.declined)
        let declinedReloaded = UserDefaultsConsentStore(suiteName: suiteName).load()
        try verify(declinedReloaded == .declined, "consent store should round-trip declined")
    }

    private static func verifyConsentGateReturnsIndeterminate() throws {
        let sessionManager = StubFaceDetectionCameraSessionManager(session: StubFaceDetectionCameraSession(frames: []))
        let detector = ClosureFaceFrameDetector { _ in false }
        let coordinator = FaceDetectionCoordinator(cameraSessionManager: sessionManager, faceDetector: detector)
        let request = FaceDetectionRequest(
            requestID: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            requestedAt: Date(timeIntervalSince1970: 5_000)
        )
        let now = Date(timeIntervalSince1970: 5_100)

        let result = coordinator.evaluate(
            request: request,
            consentState: .undetermined,
            cameraPermissionState: .authorized,
            detectionWindow: 15,
            now: now
        )

        try verify(result.outcome == .indeterminate, "undetermined consent should be indeterminate")
        try verify(result.requestID == request.requestID, "result should keep requestID")
        try verify(result.completedAt == now, "result should keep completedAt")
        try verify(sessionManager.startCallCount == 0, "gate should avoid session start")
    }

    private static func verifyPermissionGateReturnsIndeterminate() throws {
        let sessionManager = StubFaceDetectionCameraSessionManager(session: StubFaceDetectionCameraSession(frames: []))
        let detector = ClosureFaceFrameDetector { _ in false }
        let coordinator = FaceDetectionCoordinator(cameraSessionManager: sessionManager, faceDetector: detector)
        let request = FaceDetectionRequest(
            requestID: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            requestedAt: Date(timeIntervalSince1970: 5_200)
        )

        let result = coordinator.evaluate(
            request: request,
            consentState: .accepted,
            cameraPermissionState: .denied,
            detectionWindow: 15,
            now: Date(timeIntervalSince1970: 5_300)
        )

        try verify(result.outcome == .indeterminate, "permission denied should be indeterminate")
        try verify(sessionManager.startCallCount == 0, "gate should avoid session start")
    }

    private static func verifyFacePresentProducesPresentOutcome() throws {
        let session = StubFaceDetectionCameraSession(frames: [StubFaceDetectionFrame()])
        let sessionManager = StubFaceDetectionCameraSessionManager(session: session)
        let detector = ClosureFaceFrameDetector { _ in true }
        let coordinator = FaceDetectionCoordinator(cameraSessionManager: sessionManager, faceDetector: detector)
        let request = FaceDetectionRequest(
            requestID: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
            requestedAt: Date(timeIntervalSince1970: 5_400)
        )
        let now = Date(timeIntervalSince1970: 5_500)

        let result = coordinator.evaluate(
            request: request,
            consentState: .accepted,
            cameraPermissionState: .authorized,
            detectionWindow: 15,
            now: now
        )

        try verify(result.outcome == .facePresent, "face in window should be facePresent")
        try verify(result.requestID == request.requestID, "result should keep requestID")
        try verify(result.completedAt == now, "result should keep completedAt")
        try verify(session.stopCalled, "session should stop after result")
    }

    private static func verifyFaceAbsentProducesAbsentOutcome() throws {
        let session = StubFaceDetectionCameraSession(frames: [StubFaceDetectionFrame(), StubFaceDetectionFrame()])
        let sessionManager = StubFaceDetectionCameraSessionManager(session: session)
        let detector = ClosureFaceFrameDetector { _ in false }
        let coordinator = FaceDetectionCoordinator(cameraSessionManager: sessionManager, faceDetector: detector)
        let request = FaceDetectionRequest(
            requestID: UUID(uuidString: "44444444-4444-4444-4444-444444444444")!,
            requestedAt: Date(timeIntervalSince1970: 5_600)
        )

        let result = coordinator.evaluate(
            request: request,
            consentState: .accepted,
            cameraPermissionState: .authorized,
            detectionWindow: 15,
            now: Date(timeIntervalSince1970: 5_700)
        )

        try verify(result.outcome == .faceAbsent, "window with no face should be faceAbsent")
        try verify(session.stopCalled, "session should stop after absent result")
    }

    private static func verifySessionStartFailureReturnsIndeterminate() throws {
        let sessionManager = ThrowingFaceDetectionCameraSessionManager()
        let detector = ClosureFaceFrameDetector { _ in true }
        let coordinator = FaceDetectionCoordinator(cameraSessionManager: sessionManager, faceDetector: detector)
        let request = FaceDetectionRequest(
            requestID: UUID(uuidString: "55555555-5555-5555-5555-555555555555")!,
            requestedAt: Date(timeIntervalSince1970: 5_800)
        )

        let result = coordinator.evaluate(
            request: request,
            consentState: .accepted,
            cameraPermissionState: .authorized,
            detectionWindow: 15,
            now: Date(timeIntervalSince1970: 5_900)
        )

        try verify(result.outcome == .indeterminate, "session start failure should be indeterminate")
    }

    private static func verifyDetectorFailureReturnsIndeterminate() throws {
        let session = StubFaceDetectionCameraSession(frames: [StubFaceDetectionFrame()])
        let sessionManager = StubFaceDetectionCameraSessionManager(session: session)
        let detector = ThrowingFaceFrameDetector()
        let coordinator = FaceDetectionCoordinator(cameraSessionManager: sessionManager, faceDetector: detector)
        let request = FaceDetectionRequest(
            requestID: UUID(uuidString: "66666666-6666-6666-6666-666666666666")!,
            requestedAt: Date(timeIntervalSince1970: 6_000)
        )

        let result = coordinator.evaluate(
            request: request,
            consentState: .accepted,
            cameraPermissionState: .authorized,
            detectionWindow: 15,
            now: Date(timeIntervalSince1970: 6_100)
        )

        try verify(result.outcome == .indeterminate, "detector failure should be indeterminate")
        try verify(session.stopCalled, "session should stop after detector failure")
    }

    private static func verifyResultKeepsRequestIDAndStopsSession() throws {
        let session = StubFaceDetectionCameraSession(frames: [StubFaceDetectionFrame()])
        let sessionManager = StubFaceDetectionCameraSessionManager(session: session)
        let detector = ClosureFaceFrameDetector { _ in true }
        let coordinator = FaceDetectionCoordinator(cameraSessionManager: sessionManager, faceDetector: detector)
        let request = FaceDetectionRequest(
            requestID: UUID(uuidString: "77777777-7777-7777-7777-777777777777")!,
            requestedAt: Date(timeIntervalSince1970: 6_200)
        )
        let now = Date(timeIntervalSince1970: 6_300)

        let result = coordinator.evaluate(
            request: request,
            consentState: .accepted,
            cameraPermissionState: .authorized,
            detectionWindow: 15,
            now: now
        )

        try verify(result.requestID == request.requestID, "result should carry original requestID")
        try verify(result.completedAt == now, "result should carry completedAt")
        try verify(session.stopCalled, "session should stop after emitting result")
    }

    private static func verify(_ condition: Bool, _ message: String) throws {
        guard condition else {
            throw VerificationError(message)
        }
    }

    private static func makeFaceDetectionResult(
        requestID: UUID = UUID(uuidString: "88888888-8888-8888-8888-888888888888")!,
        completedAt: Date = Date(timeIntervalSince1970: 6_450),
        outcome: FaceDetectionOutcome
    ) -> FaceDetectionResult {
        .init(requestID: requestID, completedAt: completedAt, outcome: outcome)
    }

    private static func makeCandidate(
        requestID: UUID,
        occurredAt: Date
    ) -> LockMissCandidate {
        .candidate(.init(id: requestID, occurredAt: occurredAt))
    }

    private static func candidateEvent(_ candidate: LockMissCandidate) throws -> LockMissCandidateEvent {
        guard case let .candidate(event) = candidate else {
            throw VerificationError("expected candidate event")
        }
        return event
    }

    private static func candidateDate(now secondsSince1970: TimeInterval) -> Date {
        Date(timeIntervalSince1970: secondsSince1970)
    }
}

private struct VerificationError: Error, CustomStringConvertible {
    let message: String

    init(_ message: String) {
        self.message = message
    }

    var description: String {
        message
    }
}

private final class StubIdleTimeProvider: IdleTimeProviding {
    private(set) var callCount = 0
    var idleSeconds: TimeInterval?

    init(idleSeconds: TimeInterval?) {
        self.idleSeconds = idleSeconds
    }

    func fetchIdleSeconds() -> TimeInterval? {
        callCount += 1
        return idleSeconds
    }
}

private final class SequencedIdleTimeProvider: IdleTimeProviding {
    private(set) var callCount = 0
    private var values: [TimeInterval?]

    init(values: [TimeInterval?]) {
        self.values = values
    }

    func fetchIdleSeconds() -> TimeInterval? {
        callCount += 1
        guard !values.isEmpty else {
            return nil
        }
        return values.removeFirst()
    }
}

private struct ConstantRequestIDGenerator: RequestIDGenerating {
    func makeRequestID() -> UUID {
        UUID(uuidString: "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa")!
    }
}

private final class SequencedRequestIDGenerator: RequestIDGenerating {
    private let ids: [UUID]
    private var index = 0

    init(ids: [UUID]) {
        self.ids = ids
    }

    func makeRequestID() -> UUID {
        defer { index += 1 }
        return ids[min(index, ids.count - 1)]
    }
}

private struct StubFaceDetectionFrame: FaceDetectionFrame {}

private final class StubFaceDetectionCameraSessionManager: FaceDetectionCameraSessionManaging {
    private let session: StubFaceDetectionCameraSession
    private(set) var startCallCount = 0

    init(session: StubFaceDetectionCameraSession) {
        self.session = session
    }

    func startSession() throws -> any FaceDetectionCameraSession {
        startCallCount += 1
        return session
    }
}

private final class ThrowingFaceDetectionCameraSessionManager: FaceDetectionCameraSessionManaging {
    enum Failure: Error {
        case startFailed
    }

    func startSession() throws -> any FaceDetectionCameraSession {
        throw Failure.startFailed
    }
}

private final class StubFaceDetectionCameraSession: FaceDetectionCameraSession {
    private var frames: [any FaceDetectionFrame]
    private(set) var stopCalled = false

    init(frames: [any FaceDetectionFrame]) {
        self.frames = frames
    }

    func nextFrame(remainingWindow: TimeInterval) throws -> (any FaceDetectionFrame)? {
        guard !frames.isEmpty else {
            return nil
        }
        return frames.removeFirst()
    }

    func stop() {
        stopCalled = true
    }
}

private final class ClosureFaceFrameDetector: FaceFrameDetecting {
    private let closure: (any FaceDetectionFrame) throws -> Bool

    init(closure: @escaping (any FaceDetectionFrame) throws -> Bool) {
        self.closure = closure
    }

    func detectFace(in frame: any FaceDetectionFrame) throws -> Bool {
        try closure(frame)
    }
}

private final class ThrowingFaceFrameDetector: FaceFrameDetecting {
    enum Failure: Error {
        case detectionFailed
    }

    func detectFace(in frame: any FaceDetectionFrame) throws -> Bool {
        throw Failure.detectionFailed
    }
}

private final class StubScreenLockCommandRunner: ScreenLockCommandRunning {
    private let result: LockCommandContext?
    private(set) var callCount = 0

    init(result: LockCommandContext?) {
        self.result = result
    }

    func run() throws -> LockCommandContext {
        callCount += 1
        guard let result else {
            throw Failure.notConfigured
        }
        return result
    }

    private enum Failure: Error {
        case notConfigured
    }
}

private final class ThrowingScreenLockCommandRunner: ScreenLockCommandRunning {
    private(set) var callCount = 0

    func run() throws -> LockCommandContext {
        callCount += 1
        throw Failure.executionFailed
    }

    private enum Failure: Error {
        case executionFailed
    }
}

private final class ScreenLockCommandExecutionRecorder: @unchecked Sendable {
    var commands: [ScreenLockCommand] = []
}

private final class RecordingFeedbackSurface: PresentationSurface {
    private(set) var renderCount = 0
    private(set) var lastContent: FeedbackContent?

    func render(_ content: FeedbackContent) throws {
        renderCount += 1
        lastContent = content
    }
}

private func makeMenuBarController(
    store: SettingsStore,
    publisher: ControlStatePublisher,
    exitEmitter: AppExitCommandEmitter,
    defaultMonitoringEnabled: Bool
) -> MenuBarController {
    MenuBarController(
        settingsStore: store,
        publisher: publisher,
        exitCommandEmitter: exitEmitter,
        configuration: .init(defaultMonitoringEnabled: defaultMonitoringEnabled)
    )
}

private func requireSettings(from store: InMemorySettingsStore) throws -> RuntimeSettings {
    guard let settings = store.load() else {
        throw VerificationError("expected settings to be present")
    }
    return settings
}

private final class InMemorySettingsStore: SettingsStore {
    private(set) var settings: RuntimeSettings?
    private(set) var saveCount = 0

    init(settings: RuntimeSettings?) {
        self.settings = settings
    }

    func load() -> RuntimeSettings? {
        settings
    }

    func save(_ settings: RuntimeSettings) throws {
        saveCount += 1
        self.settings = settings
    }
}

private final class RecordingControlStatePublisher: ControlStatePublisher {
    private(set) var publishedSettings: [RuntimeSettings] = []

    var publishCount: Int {
        publishedSettings.count
    }

    func publish(_ settings: RuntimeSettings) {
        publishedSettings.append(settings)
    }
}

private final class RecordingAppExitCommandEmitter: AppExitCommandEmitter {
    private(set) var commands: [AppExitCommand] = []

    func emit(_ command: AppExitCommand) {
        commands.append(command)
    }
}

private final class InMemoryConsentStore: ConsentStore {
    private(set) var consentState: ConsentState?
    private(set) var loadCount = 0
    private(set) var saveCount = 0

    init(consentState: ConsentState?) {
        self.consentState = consentState
    }

    func load() -> ConsentState? {
        loadCount += 1
        return consentState
    }

    func save(_ consentState: ConsentState) throws {
        saveCount += 1
        self.consentState = consentState
    }
}

private final class RecordingConsentDialogPresenter: ConsentDialogPresenting {
    private let result: ConsentState
    private(set) var callCount = 0
    private(set) var lastLaunchContext: LaunchContext?

    init(result: ConsentState) {
        self.result = result
    }

    func presentConsent(launchContext: LaunchContext) async throws -> ConsentState {
        callCount += 1
        lastLaunchContext = launchContext
        return result
    }
}

private final class ThrowingConsentDialogPresenter: ConsentDialogPresenting {
    private(set) var callCount = 0

    func presentConsent(launchContext: LaunchContext) async throws -> ConsentState {
        callCount += 1
        throw Failure.presentFailed
    }

    private enum Failure: Error {
        case presentFailed
    }
}

private final class StubCameraPermissionService: CameraPermissionService {
    private let status: CameraPermissionStatus?
    private let requestAccessResult: Bool
    private(set) var statusCallCount = 0
    private(set) var requestAccessCallCount = 0

    init(status: CameraPermissionStatus?, requestAccessResult: Bool = false) {
        self.status = status
        self.requestAccessResult = requestAccessResult
    }

    func authorizationStatus() -> CameraPermissionStatus? {
        statusCallCount += 1
        return status
    }

    func requestAccess() async -> Bool {
        requestAccessCallCount += 1
        return requestAccessResult
    }
}
