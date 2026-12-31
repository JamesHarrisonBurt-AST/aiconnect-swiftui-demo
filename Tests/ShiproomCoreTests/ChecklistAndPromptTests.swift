import XCTest
@testable import ShiproomCore

final class ChecklistAndPromptTests: XCTestCase {
    let release = Scenario.all[0]
    let accessibility = Scenario.all[1]

    func testScenariosHaveUniqueIDsAndChecks() {
        XCTAssertEqual(Set(Scenario.all.map(\.id)).count, Scenario.all.count)
        for scenario in Scenario.all {
            XCTAssertFalse(scenario.checks.isEmpty)
            XCTAssertEqual(Set(scenario.checks).count, scenario.checks.count)
        }
    }

    func testToggleMarksAndUnmarksAnItem() {
        var checklist = Checklist()
        let item = release.checks[0]
        checklist.toggle(item, in: release)
        XCTAssertTrue(checklist.isDone(item, in: release))
        XCTAssertEqual(checklist.doneCount(in: release), 1)
        checklist.toggle(item, in: release)
        XCTAssertFalse(checklist.isDone(item, in: release))
    }

    func testScenariosKeepSeparateTicks() {
        var checklist = Checklist()
        checklist.toggle(release.checks[0], in: release)
        XCTAssertEqual(checklist.doneCount(in: accessibility), 0)
    }

    func testUnknownItemIsIgnored() {
        var checklist = Checklist()
        checklist.toggle("Not a checklist item", in: release)
        XCTAssertTrue(checklist.completed.isEmpty)
    }

    func testProgressAndReset() {
        var checklist = Checklist()
        for item in release.checks { checklist.toggle(item, in: release) }
        XCTAssertEqual(checklist.progress(in: release), 1)
        XCTAssertTrue(checklist.openItems(in: release).isEmpty)
        checklist.reset(release)
        XCTAssertEqual(checklist.progress(in: release), 0)
    }

    func testPromptListsOpenItems() {
        var checklist = Checklist()
        checklist.toggle(release.checks[0], in: release)
        let prompt = PromptComposer.prompt(for: release, checklist: checklist)
        XCTAssertTrue(prompt.hasPrefix(release.question))
        XCTAssertFalse(prompt.contains(release.checks[0]))
        XCTAssertTrue(prompt.contains(release.checks[1]))
        XCTAssertTrue(prompt.contains(release.checks[2]))
    }

    func testPromptSaysWhenChecklistIsCompleteAndAddsNote() {
        var checklist = Checklist()
        for item in release.checks { checklist.toggle(item, in: release) }
        let prompt = PromptComposer.prompt(for: release, checklist: checklist, note: "  Ask about the rollback owner.  ")
        XCTAssertTrue(prompt.contains("checklist for this review is complete"))
        XCTAssertTrue(prompt.hasSuffix("Note from me: Ask about the rollback owner."))
    }
}
