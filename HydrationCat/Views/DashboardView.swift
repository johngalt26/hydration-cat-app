import SwiftUI
import Charts

struct DashboardView: View {
    let store: HydrationStore
    @State private var selectedTab: DashboardTab = .today
    @State private var dailyData:   [(date: Date, total: Int)] = []
    @State private var weeklyData:  [(weekStart: Date, total: Int)] = []
    @State private var hourlyData:  [Int] = []
    @State private var exporter:    DataExporter?

    enum DashboardTab: String, CaseIterable { case today = "Today"; case trends = "Trends" }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()

            Picker("", selection: $selectedTab) {
                ForEach(DashboardTab.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            switch selectedTab {
            case .today:  todayTab
            case .trends: trendsTab
            }
        }
        .frame(minWidth: 400, minHeight: 480)
        .onAppear {
            store.refresh()
            exporter = DataExporter(store: store)
            reloadChartData()
        }
    }

    // MARK: - Tabs

    private var todayTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                todaySummary.padding(.horizontal, 16)
                Divider()
                drinksList.padding(.horizontal, 16)
                exportButtons.padding(.horizontal, 16).padding(.bottom, 12)
            }
            .padding(.top, 8)
        }
    }

    private var trendsTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                StreakCard(currentStreak: store.currentStreak, bestStreak: store.bestStreak)

                chartSection("Last 7 Days") {
                    DailyBarChart(dailyTotals: dailyData, goalMl: store.dailyGoalMl)
                }

                chartSection("4-Week Trend") {
                    WeeklyTrendChart(weeklyTotals: weeklyData)
                }

                chartSection("Busiest Drinking Hours") {
                    HourlyHeatmap(hourlyTotals: hourlyData)
                }
            }
            .padding(16)
        }
    }

    // MARK: - Sections

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Hydration Dashboard")
                    .font(.title2.bold())
                Text(Date.now, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var todaySummary: some View {
        VStack(spacing: 10) {
            HStack {
                Text("\(store.todayTotalMl)")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                Text("/ \(store.dailyGoalMl) ml")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .padding(.top, 12)
                Spacer()
            }
            ProgressView(value: store.todayProgress)
                .tint(progressTint)
                .scaleEffect(x: 1, y: 2, anchor: .center)
                .padding(.vertical, 4)
            HStack {
                Text(progressLabel)
                    .font(.caption)
                    .foregroundStyle(progressTint)
                Spacer()
                Text("\(store.todayEvents.count) entries")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var drinksList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Today's Log")
                .font(.headline)
            if store.todayEvents.isEmpty {
                ContentUnavailableView("No drinks logged yet", systemImage: "drop",
                                       description: Text("Log from the menu bar or tap the cat."))
            } else {
                ForEach(store.todayEvents, id: \.id) { DrinkEventRow(event: $0) }
            }
        }
    }

    private var exportButtons: some View {
        HStack(spacing: 12) {
            Button("Export CSV") { exporter?.presentCSVSavePanel() }
                .buttonStyle(.bordered)
                .controlSize(.small)
            Button("Export JSON") { exporter?.presentJSONSavePanel() }
                .buttonStyle(.bordered)
                .controlSize(.small)
            Spacer()
        }
    }

    @ViewBuilder
    private func chartSection<C: View>(_ title: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
            content()
        }
        .padding(12)
        .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Helpers

    private func reloadChartData() {
        dailyData  = store.dailyTotalsForChart(days: 7)
        weeklyData = store.weeklyTotalsForChart(weeks: 4)
        hourlyData = store.hourlyTotalsForChart()
    }

    private var progressTint: Color {
        switch store.todayProgress {
        case 0..<0.33: .red
        case 0.33..<0.66: .orange
        case 0.66..<1.0: .blue
        default: .green
        }
    }

    private var progressLabel: String {
        switch store.todayProgress {
        case 0..<0.25:  "Keep drinking! 💧"
        case 0.25..<0.5: "Quarter way there 👍"
        case 0.5..<0.75: "Halfway! Keep going 💪"
        case 0.75..<1.0: "Almost there! 🎯"
        default:          "Goal reached! 🎉"
        }
    }
}

private struct DrinkEventRow: View {
    let event: DrinkEvent

    var body: some View {
        HStack {
            Image(systemName: event.source == .detected ? "camera.fill" : "hand.tap.fill")
                .foregroundStyle(.blue)
                .frame(width: 20)
            Text("\(event.volumeMl) ml")
                .font(.subheadline)
            Spacer()
            Text(event.timestamp, style: .time)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 6))
    }
}
