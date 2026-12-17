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

    @MainActor
    func testMealDraftSurvivesFailedSaveAndRetriesOnce() async throws {
        try withMealStore { writable, readOnly in
            let pending = CoachMemoryEntry(type: .pattern, content: "Unrelated edit")
            readOnly.mainContext.autosaveEnabled = false
            readOnly.mainContext.insert(pending)

            let original = MealDraft(name: "Example", calories: 150, protein: 10, photo: .loaded(Data([1, 2, 3])))
            var draft = original
            XCTAssertThrowsError(try draft.save(in: readOnly))
            XCTAssertEqual(draft, original)
            XCTAssertEqual(readOnly.mainContext.insertedModelsArray.count, 1)
            XCTAssertTrue(pending.modelContext === readOnly.mainContext)
            XCTAssertTrue(try readOnly.mainContext.fetch(FetchDescriptor<MealLog>()).isEmpty)

            let other = CoachMemoryEntry(type: .pattern, content: "Another edit")
            writable.mainContext.autosaveEnabled = false
            writable.mainContext.insert(other)
            let meal = try XCTUnwrap(draft.save(in: writable))
            XCTAssertEqual(meal.photoData, original.photo.data)
            XCTAssertTrue(meal.modelContext === writable.mainContext)
            XCTAssertEqual(draft, MealDraft())
            XCTAssertNil(try draft.save(in: writable))

            let reader = ModelContext(writable)
            let meals = try reader.fetch(FetchDescriptor<MealLog>())
            XCTAssertEqual(meals.map(\.mealName), [original.name])
            XCTAssertEqual(meals.first?.calories, original.calories)
            XCTAssertEqual(meals.first?.protein, original.protein)
            XCTAssertEqual(meals.first?.photoData, original.photo.data)
            XCTAssertEqual(writable.mainContext.insertedModelsArray.count, 1)
            XCTAssertEqual(try reader.fetchCount(FetchDescriptor<CoachMemoryEntry>()), 0)
        }
    }

    @MainActor
    func testBlankMealNameKeepsDraft() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: MealLog.self, configurations: config)
        var draft = MealDraft(name: " \n\t", calories: 150, protein: 10)
        let original = draft
        XCTAssertNil(try draft.save(in: container))
        XCTAssertEqual(draft, original)
        XCTAssertEqual(try container.mainContext.fetchCount(FetchDescriptor<MealLog>()), 0)
    }

    @MainActor
    func testFirstPhotoAndReplacementBlockSavingUntilTheLatestLoadSucceeds() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: MealLog.self, configurations: config)
        var draft = MealDraft(name: "Example", calories: 150, protein: 10)
        let first = draft.photo.beginLoading()
        XCTAssertNil(try draft.save(in: container))
        draft.photo.finish(first, with: Data([1]))

        let replacement = draft.photo.beginLoading()
        XCTAssertNil(draft.photo.data)
        XCTAssertNil(try draft.save(in: container))
        draft.photo.finish(replacement, with: nil)
        XCTAssertEqual(draft.photo, .failed)
        XCTAssertNil(try draft.save(in: container))
        XCTAssertEqual(try container.mainContext.fetchCount(FetchDescriptor<MealLog>()), 0)

        let retry = draft.photo.beginLoading()
        draft.photo.finish(replacement, with: Data([1]))
        XCTAssertEqual(draft.photo.requestID, retry)
        draft.photo.finish(retry, with: Data([2]))
        draft.photo.finish(first, with: nil)
        let saved = try XCTUnwrap(draft.save(in: container))
        XCTAssertEqual(saved.mealName, "Example")
        XCTAssertEqual(saved.calories, 150)
        XCTAssertEqual(saved.protein, 10)
        XCTAssertEqual(saved.photoData, Data([2]))
        XCTAssertEqual(try ModelContext(container).fetch(FetchDescriptor<MealLog>()).map(\.photoData), [Data([2])])
        XCTAssertEqual(draft, MealDraft())
    }

    @MainActor
    func testSkippingAPhotoIgnoresLateResultsEvenOnTheNextDraft() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: MealLog.self, configurations: config)
        var draft = MealDraft(name: "Example", photo: .loaded(Data([1])))
        let slow = draft.photo.beginLoading()
        let failed = draft.photo.beginLoading()
        draft.photo.finish(failed, with: Data())
        XCTAssertEqual(draft.photo, .failed)
        draft.photo = .none
        draft.photo.finish(slow, with: Data([2]))
        let saved = try XCTUnwrap(draft.save(in: container))
        XCTAssertNil(saved.photoData)
        let next = draft.photo.beginLoading()
        draft.photo.finish(slow, with: nil)
        XCTAssertEqual(draft.photo.requestID, next)
    }

    #if !SWIFT_PACKAGE
    @MainActor
    func testCoachMealActionRetriesWithoutDuplicatingTheMealOrItsMemory() async throws {
        try withMealStore { writable, readOnly in
            let action = CoachAction(type: .logMeal, parameters: ["name": "Example"])
            let other = CoachAction(type: .logWorkout, parameters: [:])
            let reply = ChatMessage.assistant("Example")
            var message = RealAIChatView.DisplayedMessage(id: reply.id, base: reply, suggestedActions: [action, other])
            let blocked = LuminaViewModel(modelContext: readOnly.mainContext)
            XCTAssertThrowsError(try message.perform(action) { _ in
                try blocked.logQuickMeal(name: "Example", calories: 150, protein: 10)
            })
            XCTAssertNil(message.actionFeedback)
            XCTAssertEqual(message.suggestedActions.map(\.id), [action.id, other.id])
            XCTAssertTrue(blocked.persistedCoachMemory.isEmpty)
            XCTAssertFalse(blocked.showingPostActionFollowUp)
            XCTAssertFalse(readOnly.mainContext.hasChanges)
            XCTAssertEqual(try readOnly.mainContext.fetchCount(FetchDescriptor<MealLog>()), 0)
            XCTAssertEqual(try readOnly.mainContext.fetchCount(FetchDescriptor<CoachMemoryEntry>()), 0)

            let coach = LuminaViewModel(modelContext: writable.mainContext)
            for _ in 0..<2 {
                try message.perform(action) { _ in
                    try coach.logQuickMeal(name: "Example", calories: 150, protein: 10)
                }
            }
            XCTAssertEqual(message.actionFeedback, L("meal.logged_alert_title"))
            XCTAssertEqual(message.suggestedActions.map(\.id), [other.id])
            XCTAssertEqual(coach.persistedCoachMemory.count, 1)
            XCTAssertTrue(coach.persistedCoachMemory.first?.modelContext === writable.mainContext)
            XCTAssertTrue(coach.persistedCoachMemory.first?.content.contains("Example") == true)
            let reader = ModelContext(writable)
            XCTAssertEqual(try reader.fetch(FetchDescriptor<MealLog>()).map(\.mealName), ["Example"])
            XCTAssertEqual(try reader.fetchCount(FetchDescriptor<CoachMemoryEntry>()), 1)
        }
    }

    @MainActor
    func testMealPhotoNoteDoesNotSavePendingEditsOrUndoTheMeal() async throws {
        try withMealStore { writable, readOnly in
            var draft = MealDraft(name: "Example", photo: .loaded(Data([1, 2, 3])))
            _ = try XCTUnwrap(draft.save(in: writable))
            let blocked = LuminaViewModel(modelContext: readOnly.mainContext)
            XCTAssertThrowsError(try blocked.saveMealPhotoFeedback("Example note"))
            XCTAssertTrue(blocked.persistedCoachMemory.isEmpty)
            XCTAssertFalse(readOnly.mainContext.hasChanges)
            let reader = ModelContext(writable)
            XCTAssertEqual(try reader.fetchCount(FetchDescriptor<MealLog>()), 1)
            XCTAssertEqual(try reader.fetchCount(FetchDescriptor<CoachMemoryEntry>()), 0)

            writable.mainContext.autosaveEnabled = false
            writable.mainContext.insert(CoachMemoryEntry(type: .pattern, content: "Pending"))
            let coach = LuminaViewModel(modelContext: writable.mainContext)
            try coach.saveMealPhotoFeedback("Example note")
            XCTAssertTrue(coach.persistedCoachMemory.first?.modelContext === writable.mainContext)
            XCTAssertEqual(coach.persistedCoachMemory.map(\.content), ["Example note"])
            XCTAssertEqual(try reader.fetch(FetchDescriptor<CoachMemoryEntry>()).map(\.content), ["Example note"])
            XCTAssertEqual(writable.mainContext.insertedModelsArray.count, 1)
        }
    }
    #endif

    @MainActor
    private func withMealStore(_ test: (ModelContainer, ModelContainer) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try autoreleasepool {
            let url = directory.appendingPathComponent("Meals.store")
            let writable = try ModelContainer(for: MealLog.self, CoachMemoryEntry.self,
                configurations: ModelConfiguration(url: url, cloudKitDatabase: .none))
            let readOnly = try ModelContainer(for: MealLog.self, CoachMemoryEntry.self,
                configurations: ModelConfiguration(url: url, allowsSave: false, cloudKitDatabase: .none))
            try test(writable, readOnly)
        }
    }
}
