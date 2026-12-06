import Foundation
import Observation

enum CatMood: Sendable {
    case idle, wave, happy, sad
}

@MainActor
@Observable
final class CatViewModel {
    var mood: CatMood = .idle
    var isVisible: Bool = false

    // Callback wired by AppDelegate to trigger store.addDrink
    var onDrinkConfirmed: (() -> Void)?
    // Callback wired by AppDelegate to trigger reminder ack
    var onAcknowledge: (() -> Void)?

    func confirm() {
        onDrinkConfirmed?()
        onAcknowledge?()
        transitionTo(.happy)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.isVisible = false
            self?.mood = .idle
        }
    }

    func dismiss() {
        isVisible = false
        mood = .idle
    }

    func transitionTo(_ newMood: CatMood) {
        mood = newMood
    }
}
