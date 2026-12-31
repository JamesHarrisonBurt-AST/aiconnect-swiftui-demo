import XCTest
@testable import ShiproomCore

final class ReviewNotesTests: XCTestCase {
    func testNotesAreKeptPerScenario() throws {
        let notes = ReviewNotes(store: InMemorySecretStore())
        try notes.save("Check the rollback owner", for: Scenario.all[0])
        XCTAssertEqual(try notes.note(for: Scenario.all[0]), "Check the rollback owner")
        XCTAssertEqual(try notes.note(for: Scenario.all[1]), "")
    }

    func testEmptyNoteIsRemoved() throws {
        let store = InMemorySecretStore()
        let notes = ReviewNotes(store: store)
        try notes.save("Something", for: Scenario.all[0])
        try notes.save("   ", for: Scenario.all[0])
        XCTAssertNil(try store.read(ReviewNotes.keyPrefix + Scenario.all[0].id))
    }
}
