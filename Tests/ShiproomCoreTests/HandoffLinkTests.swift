import XCTest
@testable import ShiproomCore

final class HandoffLinkTests: XCTestCase {
    let page = URL(string: "https://example.com/shiproom/")!

    func testQuestionRidesInTheDraftFragment() {
        let url = HandoffLink.workspace(page, draft: "Should Northstar ship?")
        XCTAssertEqual(url.absoluteString, "https://example.com/shiproom/#aiconnect-draft=Should%20Northstar%20ship%3F")
    }

    func testDraftRoundTripsUnicodeAndReservedCharacters() {
        let question = "Résumé & 100% #1 + שלום 日本語"
        let url = HandoffLink.workspace(page, draft: question)
        XCTAssertEqual(HandoffLink.draft(in: url), question)
    }

    func testEncodeURIComponentMatchesJavaScript() {
        XCTAssertEqual(HandoffLink.encodeURIComponent("a b!'()*-_.~"), "a%20b!'()*-_.~")
        XCTAssertEqual(HandoffLink.encodeURIComponent("/?#&=+"), "%2F%3F%23%26%3D%2B")
        XCTAssertEqual(HandoffLink.encodeURIComponent("é"), "%C3%A9")
    }

    func testEmptyDraftLeavesThePageAsItIs() {
        XCTAssertEqual(HandoffLink.workspace(page, draft: "   "), page)
        XCTAssertEqual(HandoffLink.workspace(page, draft: nil), page)
    }

    func testPageWithAFragmentKeepsIt() {
        let anchored = URL(string: "https://example.com/shiproom/#trace")!
        XCTAssertEqual(HandoffLink.workspace(anchored, draft: "Question"), anchored)
    }

    func testDraftPastTheLimitIsLeftBehindWhole() {
        let long = String(repeating: "a", count: 4096)
        XCTAssertNotNil(HandoffLink.carriedDraft(long))
        XCTAssertNil(HandoffLink.carriedDraft(long + "a"))
        XCTAssertEqual(HandoffLink.workspace(page, draft: long + "a"), page)
        // A character outside ASCII counts by its encoded length: 455 Chinese characters encode to 4,095 characters.
        XCTAssertNotNil(HandoffLink.carriedDraft(String(repeating: "日", count: 455)))
        XCTAssertNil(HandoffLink.carriedDraft(String(repeating: "日", count: 456)))
    }

    func testNonWebAddressIsNotChanged() {
        let other = URL(string: "shiproom://workspace")!
        XCTAssertEqual(HandoffLink.workspace(other, draft: "Question"), other)
    }
}
