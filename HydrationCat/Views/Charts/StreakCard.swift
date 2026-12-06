import SwiftUI

struct StreakCard: View {
    let currentStreak: Int
    let bestStreak: Int

    var body: some View {
        HStack(spacing: 0) {
            streakCell(label: "Current", value: currentStreak, icon: "flame.fill", tint: .orange)
            Divider().frame(height: 40)
            streakCell(label: "Best", value: bestStreak, icon: "trophy.fill", tint: .yellow)
        }
        .padding(.vertical, 8)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }

    private func streakCell(label: String, value: Int, icon: String, tint: Color) -> some View {
        VStack(spacing: 2) {
            Label("\(value) day\(value == 1 ? "" : "s")", systemImage: icon)
                .font(.headline)
                .foregroundStyle(value > 0 ? tint : .secondary)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
