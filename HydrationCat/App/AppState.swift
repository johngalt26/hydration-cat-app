import Foundation
import Observation

/// Lightweight observable bridge for window management between AppKit and SwiftUI scenes.
@MainActor
@Observable
final class AppState {
    var shouldShowOnboarding: Bool = false
    var shouldShowDashboard: Bool = false

    static let shared = AppState()
    private init() {}
}
