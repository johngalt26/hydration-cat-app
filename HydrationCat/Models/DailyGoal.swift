import Foundation
import SwiftData

@Model
final class DailyGoal {
    var date: Date
    var targetMl: Int

    init(date: Date = Calendar.current.startOfDay(for: .now), targetMl: Int = 2000) {
        self.date = date
        self.targetMl = targetMl
    }
}
