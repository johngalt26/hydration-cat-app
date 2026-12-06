import Foundation
import SwiftData

@Model
final class UserProfile {
    var weightKg: Double
    var dailyGoalMl: Int
    var reminderIntervalMinutes: Int
    var workHoursStart: Int
    var workHoursEnd: Int
    var defaultDrinkVolumeMl: Int
    var isOnboardingComplete: Bool
    var catPositionRaw: String
    var isCameraEnabled: Bool

    init() {
        self.weightKg = 60.0
        self.dailyGoalMl = 2000
        self.reminderIntervalMinutes = 60
        self.workHoursStart = 8
        self.workHoursEnd = 18
        self.defaultDrinkVolumeMl = 250
        self.isOnboardingComplete = false
        self.catPositionRaw = CatPosition.bottomRight.rawValue
        self.isCameraEnabled = true
    }

    var catPosition: CatPosition {
        get { CatPosition(rawValue: catPositionRaw) ?? .bottomRight }
        set { catPositionRaw = newValue.rawValue }
    }
}

enum CatPosition: String, CaseIterable, Sendable {
    case bottomRight, bottomLeft, topRight, topLeft

    var label: String {
        switch self {
        case .bottomRight: "Bottom Right"
        case .bottomLeft: "Bottom Left"
        case .topRight: "Top Right"
        case .topLeft: "Top Left"
        }
    }
}
