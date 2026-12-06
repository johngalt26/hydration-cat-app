import Foundation
import SwiftData
import Observation
import os

@MainActor
@Observable
final class HydrationStore {
    private let modelContext: ModelContext

    private(set) var todayEvents: [DrinkEvent] = []
    private(set) var todayTotalMl: Int = 0
    private(set) var userProfile: UserProfile?
    private(set) var currentStreak: Int = 0
    private(set) var bestStreak: Int = 0

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        refresh()
    }

    // MARK: - Computed

    var dailyGoalMl: Int { userProfile?.dailyGoalMl ?? 2000 }

    var todayProgress: Double {
        guard dailyGoalMl > 0 else { return 0 }
        return min(Double(todayTotalMl) / Double(dailyGoalMl), 1.0)
    }

    var isOnboardingComplete: Bool { userProfile?.isOnboardingComplete == true }

    // MARK: - Mutations

    func addDrink(volumeMl: Int? = nil, source: DrinkSource = .manual) {
        let vol = volumeMl ?? (userProfile?.defaultDrinkVolumeMl ?? 250)
        let event = DrinkEvent(timestamp: .now, source: source, volumeMl: vol)
        modelContext.insert(event)
        save()
        loadTodayEvents()
    }

    func createProfile(weightKg: Double, workStart: Int, workEnd: Int) {
        let profile = UserProfile()
        profile.weightKg = weightKg
        profile.dailyGoalMl = max(1500, Int(weightKg * 35))
        profile.workHoursStart = workStart
        profile.workHoursEnd = workEnd
        profile.isOnboardingComplete = true
        modelContext.insert(profile)
        save()
        self.userProfile = profile
    }

    func saveProfile() {
        save()
    }

    func refresh() {
        loadProfile()
        loadTodayEvents()
        computeStreak()
    }

    // MARK: - Private

    private func save() {
        do {
            try modelContext.save()
        } catch {
            os_log(.error, "HydrationStore save failed: %{public}@", error.localizedDescription)
        }
    }

    private func loadTodayEvents() {
        let startOfDay = Calendar.current.startOfDay(for: .now)
        guard let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay) else { return }
        let descriptor = FetchDescriptor<DrinkEvent>(
            predicate: #Predicate { $0.timestamp >= startOfDay && $0.timestamp < endOfDay },
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        todayEvents = (try? modelContext.fetch(descriptor)) ?? []
        todayTotalMl = todayEvents.reduce(0) { $0 + $1.volumeMl }
    }

    private func loadProfile() {
        let descriptor = FetchDescriptor<UserProfile>()
        userProfile = try? modelContext.fetch(descriptor).first
    }

    // MARK: - Analytics

    func dailyTotalsForChart(days: Int) -> [(date: Date, total: Int)] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        guard let start = cal.date(byAdding: .day, value: -(days - 1), to: today) else { return [] }
        let descriptor = FetchDescriptor<DrinkEvent>(predicate: #Predicate { $0.timestamp >= start })
        let events = (try? modelContext.fetch(descriptor)) ?? []
        var totals: [Date: Int] = [:]
        for e in events { totals[cal.startOfDay(for: e.timestamp), default: 0] += e.volumeMl }
        return (0..<days).compactMap { offset -> (Date, Int)? in
            guard let d = cal.date(byAdding: .day, value: -((days - 1) - offset), to: today) else { return nil }
            return (d, totals[d] ?? 0)
        }
    }

    func weeklyTotalsForChart(weeks: Int) -> [(weekStart: Date, total: Int)] {
        let cal = Calendar.current
        guard let thisWeekStart = cal.dateInterval(of: .weekOfYear, for: .now)?.start,
              let start = cal.date(byAdding: .weekOfYear, value: -(weeks - 1), to: thisWeekStart) else { return [] }
        let descriptor = FetchDescriptor<DrinkEvent>(predicate: #Predicate { $0.timestamp >= start })
        let events = (try? modelContext.fetch(descriptor)) ?? []
        var weekMap: [Date: Int] = [:]
        for e in events {
            if let ws = cal.dateInterval(of: .weekOfYear, for: e.timestamp)?.start {
                weekMap[ws, default: 0] += e.volumeMl
            }
        }
        return (0..<weeks).compactMap { offset -> (Date, Int)? in
            guard let ws = cal.date(byAdding: .weekOfYear, value: offset, to: start),
                  let normalized = cal.dateInterval(of: .weekOfYear, for: ws)?.start else { return nil }
            return (normalized, weekMap[normalized] ?? 0)
        }
    }

    func hourlyTotalsForChart() -> [Int] {
        let cal = Calendar.current
        let cutoff = cal.date(byAdding: .day, value: -90, to: .now) ?? .distantPast
        let descriptor = FetchDescriptor<DrinkEvent>(predicate: #Predicate { $0.timestamp >= cutoff })
        let events = (try? modelContext.fetch(descriptor)) ?? []
        var hourly = [Int](repeating: 0, count: 24)
        for e in events { hourly[cal.component(.hour, from: e.timestamp)] += e.volumeMl }
        return hourly
    }

    func allEvents() -> [DrinkEvent] {
        let descriptor = FetchDescriptor<DrinkEvent>(sortBy: [SortDescriptor(\.timestamp)])
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    private func computeStreak() {
        let cal = Calendar.current
        let startOfToday = cal.startOfDay(for: .now)
        guard let windowStart = cal.date(byAdding: .day, value: -365, to: startOfToday) else { return }

        let descriptor = FetchDescriptor<DrinkEvent>(
            predicate: #Predicate { $0.timestamp >= windowStart }
        )
        let events = (try? modelContext.fetch(descriptor)) ?? []

        var dailyTotals: [Date: Int] = [:]
        for event in events {
            let day = cal.startOfDay(for: event.timestamp)
            dailyTotals[day, default: 0] += event.volumeMl
        }

        let goal = dailyGoalMl

        // currentStreak: include today if goal already met, then walk backward
        let startDay: Date = (dailyTotals[startOfToday] ?? 0) >= goal
            ? startOfToday
            : cal.date(byAdding: .day, value: -1, to: startOfToday)!
        var streak = 0
        var checkDay = startDay
        for _ in 0...365 {
            if (dailyTotals[checkDay] ?? 0) >= goal {
                streak += 1
                checkDay = cal.date(byAdding: .day, value: -1, to: checkDay)!
            } else {
                break
            }
        }
        currentStreak = streak

        // bestStreak: longest consecutive run across entire window
        let sortedDays = dailyTotals.keys.sorted()
        var best = 0, run = 0, prevDay: Date?
        for d in sortedDays {
            let isConsecutive: Bool
            if let prev = prevDay {
                isConsecutive = cal.date(byAdding: .day, value: 1, to: prev) == d
            } else {
                isConsecutive = true
            }
            if (dailyTotals[d] ?? 0) >= goal {
                run = isConsecutive ? run + 1 : 1
                best = max(best, run)
            } else {
                run = 0
            }
            prevDay = d
        }
        bestStreak = best
    }
}
