import XCTest
@testable import ShiproomCore

final class StepLog: @unchecked Sendable {
    private let lock = NSLock()
    private var steps: [ConversationStep] = []
    func add(_ step: ConversationStep) { lock.lock(); steps.append(step); lock.unlock() }
    var all: [ConversationStep] { lock.lock(); defer { lock.unlock() }; return steps }
}

final class ConversationRunnerTests: XCTestCase {
    func scenario(_ id: String) -> ScriptedWallet.Scenario {
        ScriptedWallet.scenarios.first { $0.id == id }!
    }

    func testToolLoopRunsUntilTheModelAnswersInText() async throws {
        let wallet = ScriptedWallet(scenario: scenario("release"))
        let log = StepLog()
        let result = try await ConversationRunner(wallet: wallet, tools: ReleaseTools()).run(question: "Ship today?") { log.add($0) }

        XCTAssertEqual(result.rounds, 3)
        XCTAssertEqual(result.toolCalls, 3)
        XCTAssertTrue(result.answer.hasPrefix("Hold the production rollout."))
        XCTAssertEqual(result.messages.map(\.role), ["system", "user", "assistant", "tool", "assistant", "tool", "tool", "assistant"])

        let requests = await wallet.requests
        XCTAssertEqual(requests.count, 3)
        XCTAssertEqual(requests[0].messages.count, 2)
        XCTAssertEqual(requests[0].tools?.count, 3)
        // The second call carries the first tool result under its call id.
        if case .tool(let callID, let content)? = requests[1].messages.last {
            XCTAssertEqual(callID, "call_1")
            XCTAssertTrue(content.contains("Northstar 2.4"))
        } else {
            XCTFail("expected the first tool result")
        }
        XCTAssertEqual(requests[2].messages.count, 7)

        let streamed = log.all.compactMap { if case .text(let delta) = $0 { return delta } else { return nil } }.joined()
        XCTAssertEqual(streamed, result.answer)
    }

    func testRejectedToolCallGoesBackToTheModelAsAnError() async throws {
        let wallet = ScriptedWallet(scenario: scenario("rejected-tool"))
        let log = StepLog()
        let result = try await ConversationRunner(wallet: wallet, tools: ReleaseTools()).run(question: "Open checks?") { log.add($0) }
        XCTAssertTrue(result.messages.contains(.tool(callID: "call_1", content: "Tool error: Invalid area")))
        XCTAssertTrue(log.all.contains { if case .toolResult(_, _, _, let failed) = $0 { return failed } else { return false } })
        XCTAssertTrue(result.answer.contains("VoiceOver"))
    }

    func testUnapprovedSiteDoesNotSendChat() async throws {
        let wallet = ScriptedWallet(scenario: scenario("not-connected"))
        do {
            _ = try await ConversationRunner(wallet: wallet, tools: ReleaseTools()).run(question: "Ship?")
            XCTFail("expected notConnected")
        } catch {
            XCTAssertEqual(error as? ConversationError, .notConnected)
        }
        let requests = await wallet.requests
        XCTAssertTrue(requests.isEmpty)
    }

    func testWalletFailureIsPassedOn() async throws {
        let wallet = ScriptedWallet(scenario: scenario("no-credit"))
        do {
            _ = try await ConversationRunner(wallet: wallet, tools: ReleaseTools()).run(question: "Ship?")
            XCTFail("expected a wallet failure")
        } catch let failure as WalletFailure {
            XCTAssertEqual(failure.code, "account_no_credit")
            XCTAssertEqual(failure.status, 402)
        }
    }

    func testInterruptedAnswerKeepsTheStreamedTextInTheSteps() async throws {
        let wallet = ScriptedWallet(scenario: scenario("interrupted"))
        let log = StepLog()
        do {
            _ = try await ConversationRunner(wallet: wallet, tools: ReleaseTools()).run(question: "Summarize") { log.add($0) }
            XCTFail("expected a wallet failure")
        } catch let failure as WalletFailure {
            XCTAssertEqual(failure.code, "answer_interrupted")
        }
        XCTAssertTrue(log.all.contains(.text("Northstar 2.4 meets its crash-free target, but ")))
    }

    func testRoundLimitStopsALoopThatNeverAnswers() async throws {
        var endless = scenario("release")
        endless.turns = Array(repeating: ScriptedWallet.toolTurn([ToolCall(id: "c", name: "get_release_brief", arguments: [:])]), count: 10)
        let wallet = ScriptedWallet(scenario: endless)
        do {
            _ = try await ConversationRunner(wallet: wallet, tools: ReleaseTools(), maxRounds: 3).run(question: "Ship?")
            XCTFail("expected tooManyRounds")
        } catch {
            XCTAssertEqual(error as? ConversationError, .tooManyRounds(3))
        }
    }

    func testEveryScenarioIsRunnable() async throws {
        for scenario in ScriptedWallet.scenarios {
            let wallet = ScriptedWallet(scenario: scenario)
            _ = try? await ConversationRunner(wallet: wallet, tools: ReleaseTools()).run(question: scenario.question)
        }
        XCTAssertEqual(ScriptedWallet.scenarios.count, 5)
    }
}
