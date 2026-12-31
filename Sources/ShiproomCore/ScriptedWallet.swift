// A stand-in for AI Wallet that answers from a script instead of a provider. It is not AI Wallet and calls no
// model: it lets the protocol lab and the tests run the page's side of the protocol, including its failures,
// without an account. Every answer it gives is written in `ScriptedWallet.Scenario`.

import Foundation

public actor ScriptedWallet: WalletTransport {
    /// One scripted chat call: the events it streams and the result or failure it ends with.
    public struct Turn: Sendable {
        public var events: [ChatEvent]
        public var outcome: Outcome
        public init(events: [ChatEvent], outcome: Outcome) {
            self.events = events
            self.outcome = outcome
        }
    }

    public enum Outcome: Sendable {
        case response(ChatResponse)
        case failure(WalletFailure)
    }

    public struct Scenario: Sendable, Identifiable {
        public var id: String
        public var title: String
        public var summary: String
        public var question: String
        public var link: WalletLink
        public var turns: [Turn]
    }

    private let link: WalletLink
    private var turns: [Turn]
    /// Each chat request the loop sent, so the lab can show what the page sent.
    public private(set) var requests: [ChatRequest] = []

    public init(scenario: Scenario) {
        self.link = scenario.link
        self.turns = scenario.turns
    }

    public func status() async throws -> WalletLink { link }

    public func chat(_ request: ChatRequest, onEvent: @escaping @Sendable (ChatEvent) -> Void) async throws -> ChatResponse {
        requests.append(request)
        guard case .connected = link else {
            throw WalletFailure(code: "site_not_connected", status: 401, message: "This site is not connected to AI Wallet")
        }
        guard !turns.isEmpty else {
            throw WalletFailure(code: "wallet_error", status: 502, message: "The script has no more answers.")
        }
        let turn = turns.removeFirst()
        for event in turn.events { onEvent(event) }
        switch turn.outcome {
        case .response(let response): return response
        case .failure(let failure): throw failure
        }
    }

    static func start(_ model: String = "scripted-model") -> ChatEvent {
        .start(providerName: "Scripted stand-in", model: model)
    }

    static func toolTurn(_ calls: [ToolCall]) -> Turn {
        Turn(events: [start()],
             outcome: .response(ChatResponse(message: AssistantMessage(content: "", toolCalls: calls),
                                             finishReason: .toolCalls, model: "scripted-model")))
    }

    static func textTurn(_ pieces: [String], finish: FinishReason = .stop) -> Turn {
        Turn(events: [start()] + pieces.map { .text(delta: $0) },
             outcome: .response(ChatResponse(message: AssistantMessage(content: pieces.joined()),
                                             finishReason: finish, model: "scripted-model",
                                             usage: TokenUsage(inputTokens: 640, outputTokens: 96, cachedInputTokens: 0))))
    }

    public static let scenarios: [Scenario] = [
        Scenario(
            id: "release", title: "Release review with tools",
            summary: "The model asks for the release brief and the quality checks, then recommends holding the rollout.",
            question: Scenario_releaseQuestion,
            link: .connected(ConnectedLink(providerName: "Scripted stand-in", model: "scripted-model")),
            turns: [
                toolTurn([ToolCall(id: "call_1", name: "get_release_brief", arguments: [:])]),
                toolTurn([
                    ToolCall(id: "call_2", name: "get_quality_checks", arguments: ["area": .string("all")]),
                    ToolCall(id: "call_3", name: "compare_rollout_options", arguments: [:]),
                ]),
                textTurn([
                    "Hold the production rollout. ",
                    "get_release_brief lists two open blockers: VoiceOver focus after modal dismissal and the rollback drill. ",
                    "get_quality_checks shows the VoiceOver check blocked (P0) and the rollback drill pending (P0). ",
                    "compare_rollout_options offers an internal pilot, which is reversible, until both are closed.",
                ]),
            ]
        ),
        Scenario(
            id: "rejected-tool", title: "A tool call the page rejects",
            summary: "The model calls get_quality_checks with an area the schema does not allow. The page returns the error and the model asks again.",
            question: "Which accessibility checks are still open for Northstar?",
            link: .connected(ConnectedLink(providerName: "Scripted stand-in", model: "scripted-model")),
            turns: [
                toolTurn([ToolCall(id: "call_1", name: "get_quality_checks", arguments: ["area": .string("design")])]),
                toolTurn([ToolCall(id: "call_2", name: "get_quality_checks", arguments: ["area": .string("accessibility")])]),
                textTurn(["One accessibility check is blocked: VoiceOver focus after modal dismissal (P0). Dynamic Type and Reduce Motion pass."]),
            ]
        ),
        Scenario(
            id: "not-connected", title: "The site is not approved",
            summary: "status returns connected: false, so the page does not send chat.",
            question: "Should Northstar 2.4 ship today?",
            link: .disconnected,
            turns: []
        ),
        Scenario(
            id: "no-credit", title: "The account runs out of credit",
            summary: "The first chat call fails with account_no_credit (402).",
            question: "Should Northstar 2.4 ship today?",
            link: .connected(ConnectedLink(providerName: "Scripted stand-in", model: "scripted-model")),
            turns: [
                Turn(events: [], outcome: .failure(WalletFailure(code: "account_no_credit", status: 402,
                                                                  message: "The account has no credit left."))),
            ]
        ),
        Scenario(
            id: "interrupted", title: "An answer cut off mid-stream",
            summary: "Text streams, then the call fails with answer_interrupted.",
            question: "Summarize the Northstar release.",
            link: .connected(ConnectedLink(providerName: "Scripted stand-in", model: "scripted-model")),
            turns: [
                Turn(events: [start(), .text(delta: "Northstar 2.4 meets its crash-free target, but ")],
                     outcome: .failure(WalletFailure(code: "answer_interrupted", status: 502,
                                                     message: "The answer was cut off."))),
            ]
        ),
    ]

    static let Scenario_releaseQuestion = "Should Northstar 2.4 ship today? Use the release tools and cite them."
}
