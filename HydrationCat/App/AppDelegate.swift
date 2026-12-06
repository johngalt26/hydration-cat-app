import AppKit
import SwiftData
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    // MARK: - Services

    private(set) var modelContainer: ModelContainer!
    private(set) var store: HydrationStore!
    private(set) var engine: ReminderEngine!
    private(set) var catViewModel: CatViewModel!
    private(set) var overlayController: CatOverlayController!

    // Phase 2 — camera pipeline
    private(set) var cameraService: CameraService!
    private var poseEngine: PoseDetectionEngine!
    private var drinkClassifier: DrinkClassifier!
    private var presenceDetector: PresenceDetector!
    private var powerMonitor: PowerMonitor!

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupServices()
        wireCallbacks()
        startEngine()
        handleFirstLaunch()
        registerSystemNotifications()
        startCameraIfEnabled()
    }

    func applicationWillTerminate(_ notification: Notification) {
        engine?.stop()
        cameraService?.stop()
        powerMonitor?.stop()
    }

    // MARK: - Setup

    private func setupServices() {
        let schema = Schema([DrinkEvent.self, DailyGoal.self, UserProfile.self])
        modelContainer = Self.makeContainer(schema: schema)
        initServices()
    }

    private static func makeContainer(schema: Schema) -> ModelContainer {
        // Try CloudKit-backed store first
        let ckConfig = CloudKitSync.makeConfiguration(schema: schema)
        if let container = try? ModelContainer(for: schema, configurations: [ckConfig]) {
            return container
        }
        // CloudKit unavailable — use local store at a fixed URL
        let storeURL = URL.applicationSupportDirectory
            .appendingPathComponent("HydrationCat")
            .appendingPathComponent("default.store")
        try? FileManager.default.createDirectory(
            at: storeURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let localConfig = ModelConfiguration(schema: schema, url: storeURL)
        if let container = try? ModelContainer(for: schema, configurations: [localConfig]) {
            return container
        }
        // Store corrupted — wipe and recreate
        let storeDir = storeURL.deletingLastPathComponent()
        try? FileManager.default.removeItem(at: storeDir)
        try? FileManager.default.createDirectory(at: storeDir, withIntermediateDirectories: true)
        if let container = try? ModelContainer(for: schema, configurations: [localConfig]) {
            return container
        }
        // Last resort: in-memory store (data won't persist across launches but app won't crash)
        return try! ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    }

    private func initServices() {
        store             = HydrationStore(modelContext: modelContainer.mainContext)
        engine            = ReminderEngine()
        catViewModel      = CatViewModel()
        overlayController = CatOverlayController(catViewModel: catViewModel)

        cameraService     = CameraService()
        poseEngine        = PoseDetectionEngine()
        drinkClassifier   = DrinkClassifier()
        presenceDetector  = PresenceDetector()
        powerMonitor      = PowerMonitor()
    }

    private func wireCallbacks() {
        // Engine fires → show cat overlay
        engine.onTrigger = { [weak self] mood in
            guard let self else { return }
            let pos = self.store.userProfile?.catPosition ?? .bottomRight
            self.overlayController.show(mood: mood, position: pos)
        }

        // Cat tapped → log drink + ack timer
        catViewModel.onDrinkConfirmed = { [weak self] in self?.store.addDrink(source: .manual) }
        catViewModel.onAcknowledge    = { [weak self] in self?.engine.acknowledge() }

        // Camera → Vision → Classifier
        // Capture services locally so @Sendable closures don't reference @MainActor self
        let pe = poseEngine!
        let dc = drinkClassifier!
        let pd = presenceDetector!

        cameraService.onFrame = { pixelBuffer in
            pe.process(pixelBuffer: pixelBuffer)
        }
        pe.onPose = { kp in
            Task { @MainActor in dc.evaluate(keypoints: kp) }
        }
        pe.onPresenceCheck = { hasFace in
            Task { @MainActor in pd.update(hasFace: hasFace) }
        }

        // Auto-log when camera detects a drink (called on @MainActor from DrinkClassifier)
        dc.onDrinkDetected = { [weak self] in
            guard let self else { return }
            self.store.addDrink(source: .detected)
            self.engine.acknowledge()
            let pos = self.store.userProfile?.catPosition ?? .bottomRight
            self.overlayController.show(mood: .happy, position: pos)
        }

        // Presence → pause/resume engine (called on @MainActor from PresenceDetector)
        pd.onPresenceChange = { [weak self] presence in
            self?.engine.setPresence(presence)
        }

        // Battery → throttle camera FPS
        powerMonitor.onThrottleChange = { [weak self] fps in
            guard let self else { return }
            if fps == 0 {
                self.cameraService.pause()
            } else {
                self.cameraService.setFPS(fps)
                if self.cameraService.state == .paused { self.cameraService.resume() }
            }
        }
    }

    private func startEngine() {
        let interval = store.userProfile?.reminderIntervalMinutes ?? 60
        engine.start(intervalMinutes: interval)
    }

    private func startCameraIfEnabled() {
        guard store.userProfile?.isCameraEnabled == true else { return }
        powerMonitor.start()
        Task { await cameraService.requestPermissionAndStart() }
    }

    private func handleFirstLaunch() {
        if !store.isOnboardingComplete {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                AppState.shared.shouldShowOnboarding = true
            }
        }
    }

    private func registerSystemNotifications() {
        let ws = NSWorkspace.shared
        ws.notificationCenter.addObserver(
            forName: NSWorkspace.willSleepNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.systemWillSleep() }
        ws.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.systemDidWake() }
    }

    private func systemWillSleep() {
        engine.pause()
        cameraService.pause()
        overlayController.hide()
    }

    private func systemDidWake() {
        engine.resume()
        cameraService.resume()
    }
}
