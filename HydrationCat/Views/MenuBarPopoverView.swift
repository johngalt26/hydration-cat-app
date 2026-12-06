import SwiftUI

struct MenuBarPopoverView: View {
    let store: HydrationStore
    let engine: ReminderEngine
    let cameraService: CameraService
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 12) {
            header
            Divider()
            progressSection
            Divider()
            quickLogButtons
            Divider()
            footerButtons
        }
        .padding(14)
        .frame(width: 240)
    }

    // MARK: - Sections

    private var header: some View {
        HStack {
            Text("🐱 Hydration Cat")
                .font(.headline)
            Spacer()
            CameraStatusBadge(state: cameraService.state)
        }
    }

    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(store.todayTotalMl) / \(store.dailyGoalMl) ml")
                    .font(.title3.bold())
                Spacer()
                Text(store.currentStreak > 0 ? "🔥 \(store.currentStreak)d streak" : "")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            ProgressView(value: store.todayProgress)
                .tint(.blue)
            HStack {
                Text(nextReminderText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(store.todayEvents.count) drinks today")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var quickLogButtons: some View {
        HStack(spacing: 8) {
            quickLogButton(label: "+150ml", ml: 150)
            quickLogButton(label: "+250ml", ml: 250)
            quickLogButton(label: "+500ml", ml: 500)
        }
    }

    private var footerButtons: some View {
        HStack {
            Button("Dashboard") {
                openWindow(id: "dashboard")
                dismiss()
            }
            .buttonStyle(.plain)
            .foregroundStyle(.blue)

            Spacer()

            Button("Settings") {
                openWindow(id: "settings")
                dismiss()
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
        .font(.footnote)
    }

    // MARK: - Helpers

    private func quickLogButton(label: String, ml: Int) -> some View {
        Button(label) {
            store.addDrink(volumeMl: ml, source: .manual)
            engine.acknowledge()
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .frame(maxWidth: .infinity)
    }

    private var nextReminderText: String {
        let secs = engine.secondsUntilDue
        if secs <= 0 { return "Reminder pending" }
        let mins = secs / 60
        return mins < 1 ? "< 1 min" : "Next: \(mins)m"
    }
}
