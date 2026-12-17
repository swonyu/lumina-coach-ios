import SwiftUI
import SwiftData

@main
struct LuminaPrototypeApp: App {
    private let sharedModelContainer: ModelContainer? = {
        let schema = Schema([
            Item.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            return nil
        }
    }()

    var body: some Scene {
        WindowGroup {
            if let sharedModelContainer {
                ContentView().modelContainer(sharedModelContainer)
            } else {
                ContentUnavailableView("Local storage unavailable", systemImage: "externaldrive.badge.exclamationmark")
            }
        }
    }
}
