import SwiftData
import XCTest
@testable import LuminaPrototype

final class LocalItemTests: XCTestCase {
    @MainActor
    func testTimestampRoundTripInMemory() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Item.self, configurations: config)
        let context = container.mainContext
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        context.insert(Item(timestamp: date))
        try context.save()
        let items = try context.fetch(FetchDescriptor<Item>())
        XCTAssertEqual(items.map(\.timestamp), [date])
    }
}
