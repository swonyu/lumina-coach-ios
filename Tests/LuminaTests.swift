import SwiftData
import XCTest
@testable import Lumina

final class LuminaTests: XCTestCase {
    @MainActor
    func testLocalCoachUsesTheOriginalRuleForFatigue() async throws {
        XCTAssertNil(CoachConfiguration.endpoint)
        XCTAssertNil(CoachConfiguration.apiKey)
        let text = try await GrokService().getEmotionalSupport(userMessage: "tired", recentHealth: [])
        XCTAssertTrue(text.lowercased().contains("recovery"))
    }

    @MainActor
    func testRecoveryScoreLimits() async {
        let sample = HealthSnapshot()
        XCTAssertEqual(RecoveryScore.calculate(from: sample).score, 70)
        sample.sleepHours = 9
        sample.heartRateVariability = 80
        sample.energyLevel = 10
        sample.sorenessLevel = 1
        XCTAssertEqual(RecoveryScore.calculate(from: sample).score, 100)
        sample.sleepHours = 5
        sample.heartRateVariability = 32
        sample.energyLevel = 1
        sample.sorenessLevel = 10
        XCTAssertEqual(RecoveryScore.calculate(from: sample).score, 0)
    }

    @MainActor
    func testAdaptivePlanThreshold() async {
        let days = (0..<3).map { _ in
            DailyCheckIn(energyLevel: 2, sorenessLevel: 5, sleepQuality: 6, stressLevel: 4, mood: .okay)
        }
        XCTAssertNil(AdaptivePlanLogic.shouldAdjustPlan(recentCheckIns: Array(days.prefix(2)), recentSnapshots: []))
        XCTAssertNotNil(AdaptivePlanLogic.shouldAdjustPlan(recentCheckIns: days, recentSnapshots: []))
    }

    @MainActor
    func testGoalProgressStaysInRange() async {
        let goal = Goal(name: "Example", targetValue: 0)
        XCTAssertEqual(goal.progress, 0)
        goal.targetValue = 10
        goal.currentValue = -1
        XCTAssertEqual(goal.progress, 0)
        goal.currentValue = 5
        XCTAssertEqual(goal.progress, 0.5)
        goal.currentValue = 11
        XCTAssertEqual(goal.progress, 1)
    }

    @MainActor
    func testEmptyStoreWithEveryAppModel() async throws {
        let schema = Schema([
            Item.self, UserProfile.self, BodyMetric.self, HealthSnapshot.self, Milestone.self,
            ProgressPhoto.self, Streak.self, MealLog.self, DailyCheckIn.self, WorkoutLog.self,
            JournalEntry.self, CoachMemoryEntry.self, Goal.self, Habit.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<UserProfile>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<HealthSnapshot>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ProgressPhoto>()), 0)
    }

    @MainActor
    func testLocalMealLogInMemory() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: MealLog.self, configurations: config)
        let context = container.mainContext
        let query = FetchDescriptor<MealLog>()
        XCTAssertTrue(try context.fetch(query).isEmpty)
        context.insert(MealLog(mealName: "Example", calories: 150, protein: 10))
        try context.save()
        XCTAssertEqual(try context.fetch(query).map(\.mealName), ["Example"])
    }
}
