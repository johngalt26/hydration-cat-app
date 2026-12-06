import XCTest
import SwiftData
@testable import HydrationCat

@MainActor
final class HydrationStoreTests: XCTestCase {

    private var container: ModelContainer!
    private var store: HydrationStore!

    override func setUpWithError() throws {
        let schema = Schema([DrinkEvent.self, DailyGoal.self, UserProfile.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        container = try ModelContainer(for: schema, configurations: [config])
        store = HydrationStore(modelContext: container.mainContext)
    }

    override func tearDownWithError() throws {
        store = nil
        container = nil
    }

    func testAddDrinkIncreasesTodayTotal() {
        XCTAssertEqual(store.todayTotalMl, 0)
        store.addDrink(volumeMl: 250)
        XCTAssertEqual(store.todayTotalMl, 250)
        store.addDrink(volumeMl: 500)
        XCTAssertEqual(store.todayTotalMl, 750)
    }

    func testCreateProfileSetsGoal() {
        store.createProfile(weightKg: 60, workStart: 8, workEnd: 18)
        XCTAssertNotNil(store.userProfile)
        XCTAssertEqual(store.dailyGoalMl, 2100) // 60 * 35
        XCTAssertTrue(store.isOnboardingComplete)
    }

    func testProgressClampsAt1() {
        store.createProfile(weightKg: 60, workStart: 8, workEnd: 18)
        for _ in 0..<20 { store.addDrink(volumeMl: 500) }
        XCTAssertEqual(store.todayProgress, 1.0)
    }

    func testAddDrinkUsesDefaultVolumeFromProfile() {
        store.createProfile(weightKg: 70, workStart: 9, workEnd: 17)
        store.userProfile?.defaultDrinkVolumeMl = 330
        store.addDrink()
        XCTAssertEqual(store.todayTotalMl, 330)
    }

    func testGoalCalculationMinimum() {
        // Very light person: 40kg → clamped to minimum 1500
        store.createProfile(weightKg: 40, workStart: 8, workEnd: 18)
        XCTAssertGreaterThanOrEqual(store.dailyGoalMl, 1500)
    }
}
