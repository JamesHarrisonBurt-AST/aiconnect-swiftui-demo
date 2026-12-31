// The page's side of an AI Connect conversation, as the protocol describes it: each chat call is one model call,
// the page runs the tool calls the model asks for and calls chat again with one tool message for each call's id,
// until the model answers in plain text. The wallet is reached through `WalletTransport`, so the same loop runs
// against the scripted stand-in wallet of the protocol lab and against test doubles.

import Foundation

public protocol WalletTransport: Sendable {
    func status() async throws -> WalletLink
    func chat(_ request: ChatRequest, onEvent: @escaping @Sendable (ChatEvent) -> Void) async throws -> ChatResponse
}

/// One step the loop took, for showing the conversation as it happens.
public enum ConversationStep: Equatable, Sendable {
    case started(providerName: String, model: String)
    case text(String)
    case toolCall(ToolCall)
    case toolResult(callID: String, name: String, result: String, failed: Bool)
    case finished(ChatResponse)
}

public struct ConversationResult: Equatable, Sendable {
    public var answer: String
    public var model: String
    public var rounds: Int
    public var toolCalls: Int
    public var messages: [ChatMessage]
}

public enum ConversationError: Error, Equatable, Sendable {
    /// The origin is not approved, so the page does not send chat.
    case notConnected
    /// The model kept asking for tools past the round limit.
    case tooManyRounds(Int)
    /// A tool call arrived without an id, which the protocol requires.
    case invalidToolCall
}

public struct ConversationRunner: Sendable {
    public static let systemPrompt = """
        You are a software release reviewer for the fictional Northstar demo. Use the provided read-only tools before         making any recommendation about release facts, quality checks, or rollout options. Cite tool names and         distinguish fictional data from advice. Never claim that you deployed, signed off, accessed production, or         changed anything. If a blocker is unresolved, recommend delaying production rollout. Be concise and actionable.
        """

    private let wallet: WalletTransport
    private let tools: ToolSource
    public let maxRounds: Int

    public init(wallet: WalletTransport, tools: ToolSource, maxRounds: Int = 6) {
        self.wallet = wallet
        self.tools = tools
        self.maxRounds = maxRounds
    }

    public func run(question: String,
                    onStep: @escaping @Sendable (ConversationStep) -> Void = { _ in }) async throws -> ConversationResult {
        guard case .connected = try await wallet.status() else { throw ConversationError.notConnected }
        var messages: [ChatMessage] = [.system(Self.systemPrompt), .user(question)]
        let definitions = tools.listTools()
        var toolCalls = 0

        for round in 1...max(1, maxRounds) {
            let response = try await wallet.chat(ChatRequest(messages: messages, tools: definitions)) { event in
                switch event {
                case .start(let providerName, let model): onStep(.started(providerName: providerName, model: model))
                case .text(let delta): onStep(.text(delta))
                }
            }
            let calls = response.message.toolCalls ?? []
            messages.append(.assistant(content: response.message.content, toolCalls: calls.isEmpty ? nil : calls))

            if calls.isEmpty || response.finishReason != .toolCalls {
                onStep(.finished(response))
                return ConversationResult(answer: response.message.content, model: response.model, rounds: round,
                                          toolCalls: toolCalls, messages: messages)
            }

            for call in calls {
                guard !call.id.isEmpty, call.id.count <= 128 else { throw ConversationError.invalidToolCall }
                onStep(.toolCall(call))
                toolCalls += 1
                do {
                    let result = try tools.callTool(call.name, arguments: call.arguments)
                    messages.append(.tool(callID: call.id, content: result))
                    onStep(.toolResult(callID: call.id, name: call.name, result: result, failed: false))
                } catch let error as ToolError {
                    // The model reads why the call failed and can ask again or answer without it.
                    let result = "Tool error: " + error.message
                    messages.append(.tool(callID: call.id, content: result))
                    onStep(.toolResult(callID: call.id, name: call.name, result: result, failed: true))
                }
            }
        }
        throw ConversationError.tooManyRounds(maxRounds)
    }
}
