import Foundation
import SwiftData

@Model
final class DrinkEvent {
    var id: UUID
    var timestamp: Date
    var sourceRaw: String
    var volumeMl: Int

    init(timestamp: Date = .now, source: DrinkSource = .manual, volumeMl: Int = 250) {
        self.id = UUID()
        self.timestamp = timestamp
        self.sourceRaw = source.rawValue
        self.volumeMl = volumeMl
    }

    var source: DrinkSource {
        DrinkSource(rawValue: sourceRaw) ?? .manual
    }
}

enum DrinkSource: String, Codable, Sendable {
    case manual
    case detected
}
