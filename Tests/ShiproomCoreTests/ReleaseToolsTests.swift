import XCTest
@testable import ShiproomCore

final class ReleaseToolsTests: XCTestCase {
    let tools = ReleaseTools()

    func testListsThreeReadOnlyToolsWithClosedSchemas() {
        let definitions = tools.listTools()
        XCTAssertEqual(definitions.map(\.name), ["get_release_brief", "get_quality_checks", "compare_rollout_options"])
        for definition in definitions {
            XCTAssertEqual(definition.inputSchema.objectValue?["additionalProperties"], .bool(false))
        }
    }

    func testReleaseBriefMatchesTheFictionalSnapshot() throws {
        let brief = try JSONValue.parse(try tools.callTool("get_release_brief", arguments: [:])).objectValue
        XCTAssertEqual(brief?["name"], .string("Northstar 2.4"))
        XCTAssertEqual(brief?["openBlockers"], .array([.string("VoiceOver focus after modal dismissal"),
                                                        .string("Rollback drill not signed off")]))
        XCTAssertEqual(brief?["owners"]?.objectValue?["rollout"], .string("Release lead"))
    }

    func testQualityChecksFilterByArea() throws {
        let all = try JSONValue.parse(try tools.callTool("get_quality_checks", arguments: ["area": .string("all")]))
        XCTAssertEqual(all, try JSONValue.parse(encodeChecks(ReleaseData.checks)))
        let accessibility = try JSONValue.parse(try tools.callTool("get_quality_checks", arguments: ["area": .string("accessibility")]))
        guard case .array(let items) = accessibility else { return XCTFail("expected a list") }
        XCTAssertEqual(items.count, 3)
        XCTAssertTrue(items.allSatisfy { $0.objectValue?["area"] == .string("accessibility") })
    }

    func testRejectsBadArguments() {
        XCTAssertThrowsError(try tools.callTool("get_quality_checks", arguments: [:])) {
            XCTAssertEqual($0 as? ToolError, ToolError("Missing required argument"))
        }
        XCTAssertThrowsError(try tools.callTool("get_quality_checks", arguments: ["area": .string("design")])) {
            XCTAssertEqual($0 as? ToolError, ToolError("Invalid area"))
        }
        XCTAssertThrowsError(try tools.callTool("get_release_brief", arguments: ["extra": .bool(true)])) {
            XCTAssertEqual($0 as? ToolError, ToolError("Unexpected argument"))
        }
        XCTAssertThrowsError(try tools.callTool("deploy", arguments: [:])) {
            XCTAssertEqual($0 as? ToolError, ToolError("Unknown tool"))
        }
    }

    func testRolloutOptionsNameTheReversibleOnes() throws {
        let options = try JSONValue.parse(try tools.callTool("compare_rollout_options", arguments: [:]))
        guard case .array(let items) = options else { return XCTFail("expected a list") }
        XCTAssertEqual(items.count, 3)
        XCTAssertEqual(items[0].objectValue?["reversible"], .bool(false))
    }

    private func encodeChecks(_ checks: [QualityCheck]) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return String(decoding: try encoder.encode(checks), as: UTF8.self)
    }
}
