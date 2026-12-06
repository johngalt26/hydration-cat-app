import Foundation
import Observation
import AppKit

enum ReminderState: Sendable {
    case idle
    case counting
    case reminded(at: Date)
}

@MainActor
@Observable
final class ReminderEngine {
    private(set) var state: ReminderState = .idle
    private(set) var secondsUntilDue: Int = 0

    // Wired by AppDelegate
    var onTrigger: ((CatMood) -> Void)?

    private var timer: Timer?
    private var intervalSeconds: Int = 3600
    private var elapsed: Int = 0

    // MARK: - Public API

    func start(intervalMinutes: Int) {
        intervalSeconds = intervalMinutes * 60
        resetCounter()
        state = .counting
        scheduleTimer()
    }

    func stop() {
        cancelTimer()
        state = .idle
    }

    func pause() {
        cancelTimer()
        // Keep state + elapsed so resume continues where stopped
    }

    func resume() {
        switch state {
        case .counting, .reminded:
            scheduleTimer()
        case .idle:
            break
        }
    }

    func acknowledge() {
        resetCounter()
        state = .counting
        scheduleTimer()
    }

    func setPresence(_ presence: PresenceState) {
        switch presence {
        case .absent:
            if case .counting = state { pause() }
        case .present:
            resume()
        case .unknown:
            break
        }
    }

    func updateInterval(_ minutes: Int) {
        intervalSeconds = minutes * 60
        if case .counting = state {
            resetCounter()
            scheduleTimer()
        }
    }

    // MARK: - Private

    private func scheduleTimer() {
        cancelTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    private func cancelTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func resetCounter() {
        elapsed = 0
        secondsUntilDue = intervalSeconds
    }

    private func tick() {
        guard case .counting = state else { return }
        elapsed += 1
        secondsUntilDue = max(0, intervalSeconds - elapsed)

        if elapsed >= intervalSeconds {
            triggerReminder()
        }
    }

    private func triggerReminder() {
        cancelTimer()
        let remindedAt = Date.now
        state = .reminded(at: remindedAt)
        onTrigger?(.wave)

        // Second reminder (sad cat) if ignored for 5 minutes
        DispatchQueue.main.asyncAfter(deadline: .now() + 300) { [weak self] in
            guard let self else { return }
            if case .reminded(let at) = self.state, at == remindedAt {
                self.onTrigger?(.sad)
            }
        }
    }
}
