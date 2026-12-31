// The fictional Northstar 2.4 release that Shiproom reviews. The same snapshot is served by the read-only tools
// of the web workspace (tools.mjs), so the native checklist and the browser tools describe one release.

import Foundation

public struct ReleaseBrief: Equatable, Sendable, Codable {
    public var name: String
    public var environment: String
    public var crashFreeSessions: Double
    public var crashFreeTarget: Double
    public var p95LaunchMs: Int
    public var launchTargetMs: Int
    public var openBlockers: [String]
}

public enum CheckState: String, Codable, Sendable, CaseIterable {
    case pass
    case blocked
    case pending
}

public struct QualityCheck: Equatable, Sendable, Codable, Identifiable {
    public var area: String
    public var check: String
    public var state: CheckState
    public var priority: String
    public var evidence: String
    public var id: String { area + ":" + check }
}

public struct RolloutOption: Equatable, Sendable, Codable, Identifiable {
    public var name: String
    public var exposurePercent: Int
    public var reversible: Bool
    public var note: String
    public var id: String { name }
}

public enum ReleaseData {
    public static let brief = ReleaseBrief(
        name: "Northstar 2.4",
        environment: "fictional demo",
        crashFreeSessions: 99.92,
        crashFreeTarget: 99.90,
        p95LaunchMs: 760,
        launchTargetMs: 900,
        openBlockers: ["VoiceOver focus after modal dismissal", "Rollback drill not signed off"]
    )

    public static let checks: [QualityCheck] = [
        QualityCheck(area: "accessibility", check: "VoiceOver focus after modal dismissal", state: .blocked, priority: "P0",
                     evidence: "Focus returns to an offscreen element."),
        QualityCheck(area: "accessibility", check: "Dynamic Type", state: .pass, priority: "P1",
                     evidence: "No clipping in accessibility sizes in sample report."),
        QualityCheck(area: "accessibility", check: "Reduce Motion", state: .pass, priority: "P1",
                     evidence: "Motion is suppressed in sample report."),
        QualityCheck(area: "rollout", check: "Rollback drill", state: .pending, priority: "P0",
                     evidence: "Release lead sign-off not recorded."),
        QualityCheck(area: "performance", check: "Launch latency", state: .pass, priority: "P1",
                     evidence: "760 ms against 900 ms budget."),
        QualityCheck(area: "performance", check: "Crash-free sessions", state: .pass, priority: "P0",
                     evidence: "99.92% against 99.90% target."),
    ]

    public static let rolloutOptions: [RolloutOption] = [
        RolloutOption(name: "Immediate full release", exposurePercent: 100, reversible: false,
                      note: "High blast radius; not suitable while P0 checks are incomplete."),
        RolloutOption(name: "Staged rollout", exposurePercent: 5, reversible: true,
                      note: "Pause before each stage. Stop if crash-free drops below 99.90% or p95 launch exceeds 900 ms."),
        RolloutOption(name: "Internal pilot", exposurePercent: 0, reversible: true,
                      note: "Release internally while P0 issues are resolved and rollback drill completes."),
    ]

    public static let checkAreas = ["all", "accessibility", "rollout", "performance"]
}
