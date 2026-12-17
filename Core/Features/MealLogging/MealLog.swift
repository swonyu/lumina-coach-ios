import Foundation
import SwiftData

@Model
final class MealLog {
    var id: UUID = UUID()
    var date: Date = Date()
    var mealName: String
    var calories: Double?
    var protein: Double?
    var carbs: Double?
    var fat: Double?
    var notes: String?
    var photoData: Data?   // Round 37: Support for meal photo logging with AI coach feedback

    @Relationship
    var owner: UserProfile?

    init(date: Date = Date(), mealName: String, calories: Double? = nil, protein: Double? = nil, carbs: Double? = nil, fat: Double? = nil, notes: String? = nil, photoData: Data? = nil) {
        self.date = date
        self.mealName = mealName
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.notes = notes
        self.photoData = photoData
    }
}

enum MealStore {
    /// Keep other pending edits out of meal saves and rollbacks.
    static func save(in container: ModelContainer, changes: (ModelContext) -> Void) throws {
        let writer = ModelContext(container)
        writer.autosaveEnabled = false
        changes(writer)
        do {
            try writer.save()
        } catch {
            writer.rollback()
            throw error
        }
    }
}

struct MealDraft: Equatable {
    var name = ""
    var calories: Double = 0
    var protein: Double = 0
    var photo: MealPhoto = .none

    @MainActor mutating func save(in container: ModelContainer) throws -> MealLog? {
        guard photo.canSave, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        let meal = MealLog(mealName: name, calories: calories, protein: protein, photoData: photo.data)
        try MealStore.save(in: container) { $0.insert(meal) }
        self = MealDraft()
        return container.mainContext.model(for: meal.persistentModelID) as? MealLog ?? meal
    }
}

enum MealPhoto: Equatable {
    case none
    case loading(UUID)
    case loaded(Data)
    case failed

    var data: Data? {
        if case let .loaded(bytes) = self { return bytes }
        return nil
    }

    var requestID: UUID? {
        if case let .loading(id) = self { return id }
        return nil
    }

    var canSave: Bool {
        switch self {
        case .none, .loaded: return true
        case .loading, .failed: return false
        }
    }

    @discardableResult
    mutating func beginLoading() -> UUID {
        let id = UUID()
        self = .loading(id)
        return id
    }

    mutating func finish(_ requestID: UUID, with bytes: Data?) {
        guard self == .loading(requestID) else { return }
        guard let bytes, !bytes.isEmpty else {
            self = .failed
            return
        }
        self = .loaded(bytes)
    }
}
