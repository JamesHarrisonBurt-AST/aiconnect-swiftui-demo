// The three read-only tools of the Shiproom web workspace, written in Swift with the same names, schemas and
// checks as tools.mjs. They read the fictional release snapshot and change nothing.

import Foundation

public struct ToolError: Error, Equatable, Sendable {
    public var message: String
    public init(_ message: String) { self.message = message }
}

public protocol ToolSource: Sendable {
    func listTools() -> [ToolDefinition]
    /// Runs a tool and returns its result as JSON text, or throws a `ToolError`.
    func callTool(_ name: String, arguments: [String: JSONValue]) throws -> String
}

public struct ReleaseTools: ToolSource {
    public init() {}

    public static let definitions: [ToolDefinition] = [
        ToolDefinition(name: "get_release_brief",
                       description: "Get the fictional Northstar release metrics, owners, and blockers.",
                       inputSchema: schema()),
        ToolDefinition(name: "get_quality_checks",
                       description: "Read fictional quality checks by area, or all checks.",
                       inputSchema: schema(properties: ["area": .object(["type": .string("string"),
                                                                          "enum": .array(ReleaseData.checkAreas.map { .string($0) })])],
                                           required: ["area"])),
        ToolDefinition(name: "compare_rollout_options",
                       description: "Read fictional rollout options and health gates; no deployment action.",
                       inputSchema: schema()),
    ]

    static func schema(properties: [String: JSONValue] = [:], required: [String] = []) -> JSONValue {
        .object([
            "type": .string("object"),
            "properties": .object(properties),
            "required": .array(required.map { .string($0) }),
            "additionalProperties": .bool(false),
        ])
    }

    public func listTools() -> [ToolDefinition] { Self.definitions }

    public func callTool(_ name: String, arguments: [String: JSONValue]) throws -> String {
        switch name {
        case "get_release_brief":
            try validate(arguments, allowed: [])
            return try encode(ReleaseBriefPayload())
        case "get_quality_checks":
            try validate(arguments, allowed: ["area"], required: ["area"])
            guard let area = arguments["area"]?.stringValue, ReleaseData.checkAreas.contains(area) else {
                throw ToolError("Invalid area")
            }
            return try encode(ReleaseData.checks.filter { area == "all" || $0.area == area })
        case "compare_rollout_options":
            try validate(arguments, allowed: [])
            return try encode(ReleaseData.rolloutOptions)
        default:
            throw ToolError("Unknown tool")
        }
    }

    private func validate(_ arguments: [String: JSONValue], allowed: [String], required: [String] = []) throws {
        if arguments.keys.contains(where: { !allowed.contains($0) }) { throw ToolError("Unexpected argument") }
        if required.contains(where: { arguments[$0] == nil }) { throw ToolError("Missing required argument") }
    }

    private func encode<T: Encodable>(_ value: T) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    /// The brief as tools.mjs returns it, owners included.
    private struct ReleaseBriefPayload: Encodable {
        let name = ReleaseData.brief.name
        let environment = ReleaseData.brief.environment
        let crashFreeSessions = ReleaseData.brief.crashFreeSessions
        let crashFreeTarget = ReleaseData.brief.crashFreeTarget
        let p95LaunchMs = ReleaseData.brief.p95LaunchMs
        let launchTargetMs = ReleaseData.brief.launchTargetMs
        let openBlockers = ReleaseData.brief.openBlockers
        let owners = ["mobile": "Mobile team", "quality": "QA team", "rollout": "Release lead"]
    }
}
