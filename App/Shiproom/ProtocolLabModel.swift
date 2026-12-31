// The view model of the protocol lab: runs the page's side of an AI Connect conversation against a scripted
// stand-in wallet and records each step for the timeline.

import Foundation
import Observation
import ShiproomCore

struct LabEntry: Identifiable, Equatable {
    enum Kind: Equatable { case status, start, text, toolCall, toolResult, toolFailure, finished, failure }
    let id = UUID()
    let kind: Kind
    let title: String
    let detail: String
}

@MainActor
@Observable
final class ProtocolLabModel {
    let scenarios = ScriptedWallet.scenarios
    var selectedID: String = ScriptedWallet.scenarios[0].id
    private(set) var entries: [LabEntry] = []
    private(set) var streamedText = ""
    private(set) var isRunning = false
    private(set) var outcome: String?
    private var runTask: Task<Void, Never>?

    var selected: ScriptedWallet.Scenario {
        scenarios.first { $0.id == selectedID } ?? scenarios[0]
    }

    func select(_ id: String) {
        guard id != selectedID else { return }
        cancel()
        selectedID = id
        clear()
    }

    func clear() {
        entries = []
        streamedText = ""
        outcome = nil
    }

    func cancel() {
        runTask?.cancel()
        runTask = nil
        isRunning = false
    }

    func run() {
        cancel()
        clear()
        isRunning = true
        let scenario = selected
        runTask = Task { [weak self] in
            await self?.perform(scenario)
        }
    }

    private func perform(_ scenario: ScriptedWallet.Scenario) async {
        let wallet = ScriptedWallet(scenario: scenario)
        let runner = ConversationRunner(wallet: wallet, tools: ReleaseTools())
        // Steps are delivered through a stream, which keeps them in the order the loop produced them.
        let (steps, continuation) = AsyncStream<ConversationStep>.makeStream()
        let collector = Task { [weak self] in
            for await step in steps { self?.record(step) }
        }
        do {
            let link = try await wallet.status()
            switch link {
            case .connected(let connected):
                append(.status, "status → connected", "providerName: \(connected.providerName)")
            case .disconnected:
                append(.status, "status → connected: false", "The page does not send chat to an origin that is not approved.")
            }
            let result = try await runner.run(question: scenario.question) { step in
                continuation.yield(step)
            }
            continuation.finish()
            await collector.value
            guard !Task.isCancelled else { return }
            outcome = "Answered in \(result.rounds) model call\(result.rounds == 1 ? "" : "s") with \(result.toolCalls) tool call\(result.toolCalls == 1 ? "" : "s")."
        } catch let failure as WalletFailure {
            continuation.finish()
            await collector.value
            append(.failure, "Wallet failure", WalletFailureCatalog.describe(failure))
            outcome = streamedText.isEmpty ? "No answer." : "The answer stopped after the text streamed so far."
        } catch ConversationError.notConnected {
            continuation.finish()
            await collector.value
            outcome = "Not connected: the visitor has to approve the site in AI Wallet first."
        } catch {
            continuation.finish()
            await collector.value
            append(.failure, "Error", String(describing: error))
            outcome = "The conversation stopped."
        }
        isRunning = false
    }

    private func record(_ step: ConversationStep) {
        switch step {
        case .started(let providerName, let model):
            append(.start, "start", "\(providerName) on \(model)")
        case .text(let delta):
            streamedText += delta
            append(.text, "text", delta)
        case .toolCall(let call):
            append(.toolCall, "tool call · \(call.name)", "id \(call.id), arguments \(JSONValue.object(call.arguments).compactJSON)")
        case .toolResult(_, let name, let result, let failed):
            append(failed ? .toolFailure : .toolResult, failed ? "tool error · \(name)" : "tool result · \(name)", result)
        case .finished(let response):
            var detail = "finishReason: \(response.finishReason.rawValue), model: \(response.model)"
            if let usage = response.usage {
                detail += ", tokens in/out: \(usage.inputTokens)/\(usage.outputTokens)"
            }
            append(.finished, "result", detail)
        }
    }

    private func append(_ kind: LabEntry.Kind, _ title: String, _ detail: String) {
        entries.append(LabEntry(kind: kind, title: title, detail: detail))
    }
}
