import AppKit
import Foundation
import AFKAlertCore

@MainActor
final class AFKAlertAppDelegate: NSObject, NSApplicationDelegate {
    private let configuration = AppConfiguration(defaultMonitoringEnabled: true)
    private let settingsStore = UserDefaultsSettingsStore()
    private let controlPublisher = SettingsRelay()
    private let exitCommandEmitter = ExitCommandRelay()
    private let consentStore = UserDefaultsConsentStore()
    private let consentDialogPresenter = SystemConsentDialogPresenter()
    private let cameraPermissionService = SystemCameraPermissionService()
    private let idleDetectionCoordinator = IdleDetectionCoordinator(idleTimeProvider: SystemIdleTimeProvider())
    private let requestIDGenerator = UUIDRequestIDGenerator()
    private let faceDetectionCoordinator = FaceDetectionCoordinator(
        cameraSessionManager: SystemCameraSessionManager(),
        faceDetector: VisionFaceDetector()
    )
    private let lockDecisionEngine = LockDecisionEngine()
    private let lockExecutionCoordinator = LockExecutionCoordinator(commandRunner: ScreenLockCommandRunner())
    private let lockMissRecordingService = LockMissRecordingService()
    private let lockMissRepository = UserDefaultsLockMissRepository()
    private let sessionLockMonitor = SessionLockStateMonitor()
    private let feedbackBuilder = FeedbackContentBuilder()

    private lazy var menuBarController = MenuBarController(
        settingsStore: settingsStore,
        publisher: controlPublisher,
        exitCommandEmitter: exitCommandEmitter,
        configuration: configuration
    )

    private lazy var consentCoordinator = ConsentCoordinator(
        consentStore: consentStore,
        consentDialogPresenter: consentDialogPresenter,
        cameraPermissionService: cameraPermissionService
    )

    private lazy var monitoringPipeline = MonitoringPipeline(
        faceDetectionCoordinator: faceDetectionCoordinator,
        lockDecisionEngine: lockDecisionEngine,
        lockExecutionCoordinator: lockExecutionCoordinator,
        lockMissRecordingService: lockMissRecordingService,
        lockMissRepository: lockMissRepository,
        sessionLockStateProvider: { [sessionLockMonitor] in
            sessionLockMonitor.currentState
        }
    )

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let consentItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let cameraPermissionItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let sessionLockItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let feedbackItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let idleStateItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let requestItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let faceDetectionItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let lockExecutionItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let monitoringToggleItem = NSMenuItem(title: "", action: #selector(toggleMonitoring(_:)), keyEquivalent: "")
    private let idleThresholdMenuItem = NSMenuItem(title: "Idle Threshold", action: nil, keyEquivalent: "")
    private let detectionWindowMenuItem = NSMenuItem(title: "Detection Window", action: nil, keyEquivalent: "")
    private let quitItem = NSMenuItem(title: "Quit", action: #selector(quitApplication(_:)), keyEquivalent: "q")

    private var currentSettings: RuntimeSettings
    private var currentConsentSnapshot = ConsentSnapshot(
        consentState: .undetermined,
        cameraPermissionState: .undetermined
    )
    private var currentSessionLockState: SessionLockState = .unlocked
    private var currentIdleState: IdleState = .active
    private var lastDetectionRequestAt: Date?
    private var lastFaceDetectionOutcome: FaceDetectionOutcome?
    private var lastLockExecutionResult: LockExecutionResult = .notExecuted
    private var idleTimer: Timer?

    override init() {
        self.currentSettings = settingsStore.load() ?? RuntimeSettings(
            monitoringEnabled: configuration.defaultMonitoringEnabled
        )
        super.init()

        controlPublisher.onPublish = { [weak self] settings in
            Task { @MainActor [weak self] in
                self?.currentSettings = settings
                self?.renderMenu()
            }
        }

        exitCommandEmitter.onEmit = { command in
            guard command == .requested else {
                return
            }
            Task { @MainActor in
                NSApplication.shared.terminate(nil)
            }
        }

        sessionLockMonitor.onChange = { [weak self] state in
            Task { @MainActor [weak self] in
                self?.currentSessionLockState = state
                self?.renderMenu()
            }
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        currentSessionLockState = sessionLockMonitor.currentState
        sessionLockMonitor.start()

        setupStatusItem()
        setupMenu()
        renderMenu()
        refreshFeedback()
        startIdleTimer()

        Task { [weak self] in
            await self?.resolveConsentOnLaunch()
        }

        print("AFKAlertApp started")
    }

    func applicationWillTerminate(_ notification: Notification) {
        idleTimer?.invalidate()
        idleTimer = nil
        sessionLockMonitor.stop()
    }

    private func setupStatusItem() {
        statusItem.button?.title = "AFK"
        statusItem.button?.toolTip = "AFK Alert"
        statusItem.menu = menu
    }

    private func setupMenu() {
        [
            consentItem,
            cameraPermissionItem,
            sessionLockItem,
            feedbackItem,
            idleStateItem,
            requestItem,
            faceDetectionItem,
            lockExecutionItem
        ].forEach {
            $0.isEnabled = false
            menu.addItem($0)
        }

        menu.addItem(.separator())

        monitoringToggleItem.target = self
        menu.addItem(monitoringToggleItem)

        idleThresholdMenuItem.submenu = makeThresholdMenu(
            selector: #selector(changeIdleThreshold(_:)),
            values: [15, 30, 60]
        )
        menu.addItem(idleThresholdMenuItem)

        detectionWindowMenuItem.submenu = makeThresholdMenu(
            selector: #selector(changeDetectionWindow(_:)),
            values: [5, 15, 30]
        )
        menu.addItem(detectionWindowMenuItem)

        menu.addItem(.separator())

        quitItem.target = self
        menu.addItem(quitItem)
    }

    private func makeThresholdMenu(selector: Selector, values: [Int]) -> NSMenu {
        let submenu = NSMenu()

        for value in values {
            let item = NSMenuItem(title: "\(value)s", action: selector, keyEquivalent: "")
            item.target = self
            item.representedObject = NSNumber(value: value)
            submenu.addItem(item)
        }

        return submenu
    }

    private func startIdleTimer() {
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(
            timeInterval: 1.0,
            target: self,
            selector: #selector(handleIdleTimerTick),
            userInfo: nil,
            repeats: true
        )
        RunLoop.main.add(idleTimer!, forMode: .common)
    }

    private func resolveConsentOnLaunch() async {
        let launchContext = LaunchContext(isFirstLaunch: consentStore.load() == nil)
        let snapshot = await consentCoordinator.resolveConsent(launchContext: launchContext)
        currentConsentSnapshot = snapshot
        renderMenu()
        print("AFKAlertApp consent resolved: \(snapshot.consentState.rawValue)/\(snapshot.cameraPermissionState.rawValue)")
    }

    @objc
    private func handleIdleTimerTick() {
        let now = Date()
        let snapshot = idleDetectionCoordinator.evaluate(
            now: now,
            idleThreshold: currentSettings.idleThreshold.seconds,
            monitoringEnabled: currentSettings.monitoringEnabled
        )

        currentIdleState = snapshot.idleState

        if let request = snapshot.faceDetectionRequest {
            runMonitoringPipeline(for: request)
        } else if shouldPerformPeriodicIdleRecheck(at: now) {
            runMonitoringPipeline(
                for: .init(
                    requestID: requestIDGenerator.makeRequestID(),
                    requestedAt: now
                )
            )
        }

        renderMenu()
    }

    @discardableResult
    private func runMonitoringPipeline(for request: FaceDetectionRequest) -> Bool {
        let consentSnapshot = currentConsentSnapshot
        let settings = currentSettings

        let started = monitoringPipeline.processIfNeeded(
            request: request,
            consentSnapshot: consentSnapshot,
            settings: settings
        ) { [weak self] result in
            guard let self else {
                return
            }

            self.lastFaceDetectionOutcome = result.faceDetectionResult.outcome
            self.lastLockExecutionResult = result.lockExecutionResult

            self.applyFeedback(from: result.recordingOutput)
            self.renderMenu()

            print(
                "AFKAlert pipeline: face=\(result.faceDetectionResult.outcome.rawValue) " +
                "lock=\(result.lockExecutionResult.rawValue) " +
                "required=\(result.decisionSnapshot.lockRequired.rawValue)"
            )
        }

        if started {
            lastDetectionRequestAt = request.requestedAt
        }

        return started
    }

    private func shouldPerformPeriodicIdleRecheck(at now: Date) -> Bool {
        guard currentSettings.monitoringEnabled else {
            return false
        }
        guard currentIdleState == .idle else {
            return false
        }
        guard currentSessionLockState == .unlocked else {
            return false
        }
        guard currentConsentSnapshot.consentState == .accepted else {
            return false
        }
        guard currentConsentSnapshot.cameraPermissionState == .authorized else {
            return false
        }

        guard let lastDetectionRequestAt else {
            return true
        }

        return now.timeIntervalSince(lastDetectionRequestAt) >= periodicIdleRecheckInterval
    }

    private var periodicIdleRecheckInterval: TimeInterval {
        max(currentSettings.idleThreshold.seconds, currentSettings.detectionWindow.seconds)
    }

    @objc
    private func toggleMonitoring(_ sender: Any?) {
        menuBarController.handle(.toggleMonitoring(!currentSettings.monitoringEnabled))
    }

    @objc
    private func changeIdleThreshold(_ sender: NSMenuItem) {
        guard let value = (sender.representedObject as? NSNumber)?.doubleValue else {
            return
        }
        menuBarController.handle(.changeIdleThreshold(value))
    }

    @objc
    private func changeDetectionWindow(_ sender: NSMenuItem) {
        guard let value = (sender.representedObject as? NSNumber)?.doubleValue else {
            return
        }
        menuBarController.handle(.changeDetectionWindow(value))
    }

    @objc
    private func quitApplication(_ sender: Any?) {
        menuBarController.handle(.quitApp)
    }

    private func renderMenu() {
        statusItem.button?.title = currentSettings.monitoringEnabled ? "AFK" : "AFK Off"

        consentItem.title = "Consent: \(label(for: currentConsentSnapshot.consentState))"
        cameraPermissionItem.title = "Camera: \(label(for: currentConsentSnapshot.cameraPermissionState))"
        sessionLockItem.title = "Session Lock: \(currentSessionLockState == .locked ? "Locked" : "Unlocked")"
        idleStateItem.title = "Idle State: \(currentIdleState == .idle ? "Idle" : "Active")"
        requestItem.title = "Last Detection Request: \(formattedRequestDate())"
        faceDetectionItem.title = "Last Face Result: \(label(for: lastFaceDetectionOutcome))"
        lockExecutionItem.title = "Last Lock Result: \(lastLockExecutionResult.rawValue)"

        monitoringToggleItem.title = currentSettings.monitoringEnabled ? "Disable Monitoring" : "Enable Monitoring"
        monitoringToggleItem.state = currentSettings.monitoringEnabled ? .on : .off

        updateSelectionStates(
            in: idleThresholdMenuItem.submenu,
            selectedValue: currentSettings.idleThreshold.seconds
        )
        updateSelectionStates(
            in: detectionWindowMenuItem.submenu,
            selectedValue: currentSettings.detectionWindow.seconds
        )

        refreshFeedback()
    }

    private func refreshFeedback() {
        let aggregate = lockMissRepository.load()
        let calculator = DailyAggregationCalculator()
        let todayKey = calculator.dayKey(for: Date())
        let daily = DailyLockMissCount(value: aggregate.dailyCounts[todayKey, default: 0])
        let total = TotalLockMissCount(value: aggregate.totalCount)
        applyFeedback(daily: daily, total: total)
    }

    private func applyFeedback(from output: RecordingOutput) {
        applyFeedback(daily: output.dailyLockMissCount, total: output.totalLockMissCount)
    }

    private func applyFeedback(daily: DailyLockMissCount, total: TotalLockMissCount?) {
        if let content = feedbackBuilder.build(daily: daily, total: total) {
            feedbackItem.title = content.message
        } else {
            feedbackItem.title = "Feedback unavailable"
        }
    }

    private func updateSelectionStates(in menu: NSMenu?, selectedValue: TimeInterval) {
        guard let menu else {
            return
        }

        for item in menu.items {
            let value = (item.representedObject as? NSNumber)?.doubleValue
            item.state = value == selectedValue ? .on : .off
        }
    }

    private func formattedRequestDate() -> String {
        guard let lastDetectionRequestAt else {
            return "None"
        }

        let formatter = DateFormatter()
        formatter.timeStyle = .medium
        formatter.dateStyle = .none
        return formatter.string(from: lastDetectionRequestAt)
    }

    private func label(for consentState: ConsentState) -> String {
        switch consentState {
        case .undetermined:
            return "Undetermined"
        case .accepted:
            return "Accepted"
        case .declined:
            return "Declined"
        }
    }

    private func label(for permissionState: CameraPermissionState) -> String {
        switch permissionState {
        case .undetermined:
            return "Undetermined"
        case .authorized:
            return "Authorized"
        case .denied:
            return "Denied"
        }
    }

    private func label(for outcome: FaceDetectionOutcome?) -> String {
        guard let outcome else {
            return "None"
        }

        switch outcome {
        case .facePresent:
            return "Face Present"
        case .faceAbsent:
            return "Face Absent"
        case .indeterminate:
            return "Indeterminate"
        }
    }
}

private final class SettingsRelay: ControlStatePublisher {
    var onPublish: ((RuntimeSettings) -> Void)?

    func publish(_ settings: RuntimeSettings) {
        onPublish?(settings)
    }
}

private final class ExitCommandRelay: AppExitCommandEmitter {
    var onEmit: ((AppExitCommand) -> Void)?

    func emit(_ command: AppExitCommand) {
        onEmit?(command)
    }
}
