import Foundation

private enum ClassifierState {
    case idle
    case candidate(since: Date)
    case cooldown(until: Date)
}

@MainActor
@Observable
final class DrinkClassifier {
    static let ratioThreshold: CGFloat = 0.4
    static let sustainedSeconds: TimeInterval = 1.5
    static let cooldownSeconds: TimeInterval = 180.0

    var onDrinkDetected: (() -> Void)?
    private var state: ClassifierState = .idle

    func evaluate(keypoints: PoseKeypoints) {
        guard let ratio = keypoints.minWristToNoseRatio else {
            // Lost keypoints — reset candidate
            if case .candidate = state { state = .idle }
            return
        }

        let now = Date.now

        switch state {
        case .idle:
            if ratio < Self.ratioThreshold {
                state = .candidate(since: now)
            }

        case .candidate(let since):
            if ratio < Self.ratioThreshold {
                if now.timeIntervalSince(since) >= Self.sustainedSeconds {
                    state = .cooldown(until: now.addingTimeInterval(Self.cooldownSeconds))
                    onDrinkDetected?()
                }
            } else {
                state = .idle
            }

        case .cooldown(let until):
            if now >= until { state = .idle }
        }
    }

    func reset() { state = .idle }
}
