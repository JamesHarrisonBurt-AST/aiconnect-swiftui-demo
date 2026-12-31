import XCTest
@testable import ShiproomCore

final class WalletProtocolTests: XCTestCase {
    func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try JSONDecoder().decode(T.self, from: Data(json.utf8))
    }

    func testConnectedLinkFromTheProtocolExample() throws {
        let link = try decode(WalletLink.self, #"{ "connected": true, "providerName": "ChatGPT", "model": "gpt-6-luna" }"#)
        XCTAssertEqual(link, .connected(ConnectedLink(providerName: "ChatGPT", model: "gpt-6-luna")))
    }

    func testDisconnectedLink() throws {
        XCTAssertEqual(try decode(WalletLink.self, #"{ "connected": false }"#), .disconnected)
    }

    func testLinkWithReadsAndDictation() throws {
        let link = try decode(WalletLink.self, #"""
            { "connected": true, "providerName": "Auto", "reads": { "image": true, "pdf": false },
              "dictation": "live", "toolImages": true }
            """#)
        guard case .connected(let connected) = link else { return XCTFail("expected a connected link") }
        XCTAssertNil(connected.model)
        XCTAssertEqual(connected.reads, ConnectedLink.Reads(image: true, pdf: false))
        XCTAssertEqual(connected.dictation, .live)
        XCTAssertEqual(connected.toolImages, true)
    }

    func testLinkRoundTrip() throws {
        let link = WalletLink.connected(ConnectedLink(providerName: "Claude", model: "claude-haiku-5-5"))
        let data = try JSONEncoder().encode(link)
        XCTAssertEqual(try JSONDecoder().decode(WalletLink.self, from: data), link)
        let off = try JSONEncoder().encode(WalletLink.disconnected)
        XCTAssertEqual(String(decoding: off, as: UTF8.self), #"{"connected":false}"#)
    }

    func testStreamEventsFromTheProtocolExample() throws {
        XCTAssertEqual(try decode(ChatEvent.self, #"{ "kind": "start", "providerName": "Claude", "model": "claude-haiku-5-5" }"#),
                       .start(providerName: "Claude", model: "claude-haiku-5-5"))
        XCTAssertEqual(try decode(ChatEvent.self, #"{ "kind": "text", "delta": "Piranesi suits " }"#), .text(delta: "Piranesi suits "))
        XCTAssertThrowsError(try decode(ChatEvent.self, #"{ "kind": "other" }"#))
    }

    func testChatResultWithToolCalls() throws {
        let response = try decode(ChatResponse.self, #"""
            { "message": { "role": "assistant", "content": "",
                "toolCalls": [{ "id": "call_1", "name": "search_books", "arguments": { "mood": "calm", "limit": 3 } }] },
              "finishReason": "toolCalls", "model": "gpt-6-luna",
              "usage": { "inputTokens": 412, "outputTokens": 21, "cachedInputTokens": 0 } }
            """#)
        XCTAssertEqual(response.finishReason, .toolCalls)
        XCTAssertEqual(response.message.toolCalls?.first?.arguments["mood"], .string("calm"))
        XCTAssertEqual(response.message.toolCalls?.first?.arguments["limit"], .number(3))
        XCTAssertEqual(response.usage?.inputTokens, 412)
    }

    func testMessagesRoundTripWithTheirRoles() throws {
        let messages: [ChatMessage] = [
            .system("Review the release."),
            .user("Should it ship?"),
            .assistant(content: "", toolCalls: [ToolCall(id: "call_1", name: "get_release_brief", arguments: [:])]),
            .tool(callID: "call_1", content: "{}"),
            .assistant(content: "Hold.", toolCalls: nil),
        ]
        let data = try JSONEncoder().encode(messages)
        XCTAssertEqual(try JSONDecoder().decode([ChatMessage].self, from: data), messages)
        let json = String(decoding: data, as: UTF8.self)
        XCTAssertTrue(json.contains(#""toolCallId":"call_1""#))
        XCTAssertThrowsError(try decode([ChatMessage].self, #"[{ "role": "nobody", "content": "" }]"#))
    }

    func testWholeNumbersAreWrittenWithoutDecimals() {
        XCTAssertEqual(JSONValue.number(3).compactJSON, "3")
        XCTAssertEqual(JSONValue.object(["b": .number(1.5), "a": .bool(true)]).compactJSON, #"{"a":true,"b":1.5}"#)
    }

    func testFailureCatalogHasEveryCodeOnce() {
        let codes = WalletFailureCatalog.entries.map(\.code)
        XCTAssertEqual(codes.count, 29)
        XCTAssertEqual(Set(codes).count, codes.count)
        XCTAssertEqual(WalletFailureCatalog.entry(for: "site_not_connected")?.status, "401")
    }

    func testFailureDescriptions() {
        XCTAssertEqual(WalletFailureCatalog.describe(WalletFailure(code: "wallet_locked", status: 403, message: "locked")),
                       "wallet_locked: The wallet is locked because the visitor closed the unlock window or the wallet locked.")
        XCTAssertEqual(WalletFailureCatalog.describe(WalletFailure(code: nil, status: 400, message: "Bad request")), "Bad request")
        XCTAssertEqual(WalletFailureCatalog.describe(WalletFailure(code: "future_code", status: nil, message: "Something new")),
                       "future_code: Something new")
    }
}
