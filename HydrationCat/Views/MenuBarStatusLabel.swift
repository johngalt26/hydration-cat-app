import SwiftUI

/// Status bar icon showing today's hydration progress (drop fills as goal approached).
struct MenuBarStatusLabel: View {
    let progress: Double

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: fillIcon)
                .symbolRenderingMode(.multicolor)
        }
    }

    private var fillIcon: String {
        switch progress {
        case 0..<0.25: "drop"
        case 0.25..<0.5: "drop.halffull"
        case 0.5..<0.75: "drop.halffull"
        case 0.75..<1.0: "drop.fill"
        default: "drop.fill"
        }
    }
}
