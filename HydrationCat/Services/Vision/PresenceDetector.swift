import Foundation

enum PresenceState: Sendable, Equatable {
    case unknown, present, absent
}

@MainActor
@Observable
final class PresenceDetector {
    private(set) var state: PresenceState = .unknown
    var onPresenceChange: ((PresenceState) -> Void)?

    func update(hasFace: Bool) {
        let newState: PresenceState = hasFace ? .present : .absent
        guard newState != state else { return }
        state = newState
        onPresenceChange?(newState)
    }
}
