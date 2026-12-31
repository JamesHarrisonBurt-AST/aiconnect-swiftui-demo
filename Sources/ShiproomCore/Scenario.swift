// The review scenarios a person picks in the app, each with a suggested question and a local checklist.

import Foundation

public struct Scenario: Identifiable, Hashable, Sendable, Codable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let symbol: String
    public let question: String
    public let checks: [String]

    public init(id: String, title: String, subtitle: String, symbol: String, question: String, checks: [String]) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.symbol = symbol
        self.question = question
        self.checks = checks
    }

    public static let all: [Scenario] = [
        Scenario(
            id: "release", title: "Release readiness", subtitle: "Find the release blockers", symbol: "checkmark.seal",
            question: "Use the release brief and checklist tools to recommend a go/no-go decision for the fictional Northstar release. Cite the outstanding checks and propose a rollout plan.",
            checks: ["Verify crash-free sessions", "Review unanswered accessibility checks", "Confirm rollback ownership"]
        ),
        Scenario(
            id: "accessibility", title: "Accessibility audit", subtitle: "Make every interaction usable", symbol: "accessibility",
            question: "Look up the fictional Northstar accessibility checklist. Prioritize incomplete checks, describe reproduction steps and propose acceptance criteria.",
            checks: ["VoiceOver focus order", "Dynamic Type at accessibility sizes", "Reduce Motion and contrast"]
        ),
        Scenario(
            id: "rollout", title: "Progressive rollout", subtitle: "Compare deployment strategies", symbol: "arrow.triangle.branch",
            question: "Compare the rollout options for fictional Northstar using the read-only rollout tool. Recommend a reversible strategy and explain explicit monitoring and rollback thresholds.",
            checks: ["Choose a reversible rollout", "Set measurable health gates", "Document recovery triggers"]
        ),
    ]
}
