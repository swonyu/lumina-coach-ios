import SwiftUI
import SwiftData

@main
struct LuminaApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: [
            Item.self,
            UserProfile.self,
            BodyMetric.self,
            HealthSnapshot.self,
            Milestone.self,
            ProgressPhoto.self,
            Streak.self,
            MealLog.self,
            DailyCheckIn.self,
            WorkoutLog.self,
            JournalEntry.self,
            CoachMemoryEntry.self,   // Round 6: Persisted coach intelligence
            Goal.self,               // Round 13: Real coach-adjustable goals
            Habit.self               // Round 37: Coach-driven habits
        ])
    }
}
