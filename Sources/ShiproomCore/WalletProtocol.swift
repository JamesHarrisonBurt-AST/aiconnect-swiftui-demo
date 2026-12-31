// Swift models of the AI Wallet protocol (https://tensorpass.app/docs/protocol/wallet-provider): the link that
// status and connect return, the chat messages, tools and options a page sends, the events a chat streams, the
// chat result and the failure codes. AI Wallet places window.aiwallet in browser pages only, so nothing here
// talks to a wallet. The protocol lab uses these types to run the page's side of a conversation against a
// scripted stand-in wallet, and to read recorded protocol messages.

import Foundation

/// The four methods a page calls on window.aiwallet.request.
public enum WalletMethod: String, Codable, Sendable, CaseIterable {
    case status, connect, disconnect, chat
}

/// What status and connect return for the page's origin.
public enum WalletLink: Equatable, Sendable, Codable {
    case disconnected
    case connected(ConnectedLink)

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if try container.decode(Bool.self, forKey: .connected) {
            self = .connected(try ConnectedLink(from: decoder))
        } else {
            self = .disconnected
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .disconnected:
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(false, forKey: .connected)
        case .connected(let link):
            try link.encode(to: encoder)
        }
    }

    private enum CodingKeys: String, CodingKey { case connected }
}

public struct ConnectedLink: Equatable, Sendable, Codable {
    public struct Reads: Equatable, Sendable, Codable {
        public var image: Bool
        public var pdf: Bool
        public init(image: Bool, pdf: Bool) { self.image = image; self.pdf = pdf }
    }

    public enum Dictation: String, Sendable, Codable { case live, file, none }

    public var connected: Bool = true
    /// The display name of the account, such as "ChatGPT", or "Auto".
    public var providerName: String
    public var model: String?
    public var reads: Reads?
    public var dictation: Dictation?
    public var toolImages: Bool?

    public init(providerName: String, model: String? = nil, reads: Reads? = nil, dictation: Dictation? = nil,
                toolImages: Bool? = nil) {
        self.providerName = providerName
        self.model = model
        self.reads = reads
        self.dictation = dictation
        self.toolImages = toolImages
    }
}

public struct ToolCall: Equatable, Sendable, Codable, Identifiable {
    public var id: String
    public var name: String
    public var arguments: [String: JSONValue]

    public init(id: String, name: String, arguments: [String: JSONValue]) {
        self.id = id
        self.name = name
        self.arguments = arguments
    }
}

public struct ToolDefinition: Equatable, Sendable, Codable {
    public var name: String
    public var description: String
    public var inputSchema: JSONValue

    public init(name: String, description: String, inputSchema: JSONValue) {
        self.name = name
        self.description = description
        self.inputSchema = inputSchema
    }
}

/// A message of the conversation the page sends with each chat call. The wallet stores no conversation.
public enum ChatMessage: Equatable, Sendable, Codable {
    case system(String)
    case user(String)
    case assistant(content: String, toolCalls: [ToolCall]?)
    case tool(callID: String, content: String)

    private enum CodingKeys: String, CodingKey {
        case role, content, toolCalls, toolCallId
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let role = try container.decode(String.self, forKey: .role)
        switch role {
        case "system":
            self = .system(try container.decode(String.self, forKey: .content))
        case "user":
            self = .user(try container.decode(String.self, forKey: .content))
        case "assistant":
            self = .assistant(content: try container.decode(String.self, forKey: .content),
                              toolCalls: try container.decodeIfPresent([ToolCall].self, forKey: .toolCalls))
        case "tool":
            self = .tool(callID: try container.decode(String.self, forKey: .toolCallId),
                         content: try container.decode(String.self, forKey: .content))
        default:
            throw DecodingError.dataCorruptedError(forKey: .role, in: container, debugDescription: "Unknown role \(role)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .system(let text):
            try container.encode("system", forKey: .role)
            try container.encode(text, forKey: .content)
        case .user(let text):
            try container.encode("user", forKey: .role)
            try container.encode(text, forKey: .content)
        case .assistant(let content, let toolCalls):
            try container.encode("assistant", forKey: .role)
            try container.encode(content, forKey: .content)
            try container.encodeIfPresent(toolCalls, forKey: .toolCalls)
        case .tool(let callID, let content):
            try container.encode("tool", forKey: .role)
            try container.encode(callID, forKey: .toolCallId)
            try container.encode(content, forKey: .content)
        }
    }

    public var role: String {
        switch self {
        case .system: return "system"
        case .user: return "user"
        case .assistant: return "assistant"
        case .tool: return "tool"
        }
    }
}

public struct GenerationOptions: Equatable, Sendable, Codable {
    public var maxTokens: Int?
    public var parallelToolCalls: Bool?
    public init(maxTokens: Int? = nil, parallelToolCalls: Bool? = nil) {
        self.maxTokens = maxTokens
        self.parallelToolCalls = parallelToolCalls
    }
}

/// The params of a chat call.
public struct ChatRequest: Equatable, Sendable, Codable {
    public var messages: [ChatMessage]
    public var tools: [ToolDefinition]?
    public var options: GenerationOptions?

    public init(messages: [ChatMessage], tools: [ToolDefinition]? = nil, options: GenerationOptions? = nil) {
        self.messages = messages
        self.tools = tools
        self.options = options
    }
}

/// An event the wallet streams through onEvent during a chat.
public enum ChatEvent: Equatable, Sendable, Codable {
    case start(providerName: String, model: String)
    case text(delta: String)

    private enum CodingKeys: String, CodingKey { case kind, providerName, model, delta }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(String.self, forKey: .kind) {
        case "start":
            self = .start(providerName: try container.decode(String.self, forKey: .providerName),
                          model: try container.decode(String.self, forKey: .model))
        case "text":
            self = .text(delta: try container.decode(String.self, forKey: .delta))
        case let other:
            throw DecodingError.dataCorruptedError(forKey: .kind, in: container, debugDescription: "Unknown event \(other)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .start(let providerName, let model):
            try container.encode("start", forKey: .kind)
            try container.encode(providerName, forKey: .providerName)
            try container.encode(model, forKey: .model)
        case .text(let delta):
            try container.encode("text", forKey: .kind)
            try container.encode(delta, forKey: .delta)
        }
    }
}

public enum FinishReason: String, Sendable, Codable {
    case stop, length, toolCalls, contentFilter
}

public struct TokenUsage: Equatable, Sendable, Codable {
    public var inputTokens: Int
    public var outputTokens: Int
    public var cachedInputTokens: Int
    public init(inputTokens: Int, outputTokens: Int, cachedInputTokens: Int) {
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cachedInputTokens = cachedInputTokens
    }
}

public struct AssistantMessage: Equatable, Sendable, Codable {
    public var role: String
    public var content: String
    public var toolCalls: [ToolCall]?
    public init(content: String, toolCalls: [ToolCall]? = nil) {
        self.role = "assistant"
        self.content = content
        self.toolCalls = toolCalls
    }
}

/// The result of one chat call, which is one model call.
public struct ChatResponse: Equatable, Sendable, Codable {
    public var message: AssistantMessage
    public var finishReason: FinishReason
    public var model: String
    public var usage: TokenUsage?

    public init(message: AssistantMessage, finishReason: FinishReason, model: String, usage: TokenUsage? = nil) {
        self.message = message
        self.finishReason = finishReason
        self.model = model
        self.usage = usage
    }
}

/// A failed wallet request: its code from the protocol's error table, and its status.
public struct WalletFailure: Error, Equatable, Sendable, Codable {
    public var code: String?
    public var status: Int?
    public var message: String

    public init(code: String?, status: Int?, message: String) {
        self.code = code
        self.status = status
        self.message = message
    }
}

/// The failure codes of the wallet protocol and what each means, from the protocol's error table.
public enum WalletFailureCatalog {
    public struct Entry: Equatable, Sendable, Identifiable {
        public var code: String
        public var status: String
        public var meaning: String
        public var id: String { code }
    }

    public static let entries: [Entry] = [
        Entry(code: "plan_inactive", status: "402", meaning: "The TensorPass plan of the account in use has no active subscription."),
        Entry(code: "plan_budget_spent", status: "429", meaning: "The TensorPass plan used its budget for the month."),
        Entry(code: "plan_level_not_included", status: "403", meaning: "The plan does not include the level of intelligence asked."),
        Entry(code: "account_signed_out", status: "401 or 403", meaning: "The provider refused the account's sign in, or the plan's token."),
        Entry(code: "account_key_invalid", status: "the provider's", meaning: "The provider refused the account's API key."),
        Entry(code: "account_no_credit", status: "402", meaning: "The account has no credit left."),
        Entry(code: "account_limit", status: "429, or 402 and 403 on OpenRouter", meaning: "The account has reached its provider's current limit."),
        Entry(code: "conversation_too_long", status: "413 or the provider's", meaning: "The conversation exceeds the model's context window or the wallet's limit."),
        Entry(code: "provider_down", status: "5xx", meaning: "The provider is out of service."),
        Entry(code: "provider_unreachable", status: "502", meaning: "The wallet could not reach the provider because of a network failure."),
        Entry(code: "model_unavailable", status: "404 or the provider's", meaning: "The provider does not offer the model because it is unknown or retired."),
        Entry(code: "provider_refused", status: "the provider's", meaning: "The provider refused the request for another reason."),
        Entry(code: "answer_interrupted", status: "the provider's, 502 or 504", meaning: "The answer was cut off after its first text."),
        Entry(code: "site_busy", status: "429", meaning: "The origin has as many chats running, or started in the last minute, as it may."),
        Entry(code: "site_daily_limit", status: "429", meaning: "The origin's remaining tokens for the day do not cover the chat's share."),
        Entry(code: "site_dictation_limit", status: "429", meaning: "The origin has used all its dictation minutes for the day."),
        Entry(code: "wallet_locked", status: "403", meaning: "The wallet is locked because the visitor closed the unlock window or the wallet locked."),
        Entry(code: "wallet_not_set_up", status: "403", meaning: "The visitor closed the setup window of a wallet that has no vault yet."),
        Entry(code: "no_account", status: "403", meaning: "The origin's account no longer exists, or the origin uses Auto and the wallet has no account."),
        Entry(code: "account_removed", status: "499", meaning: "The visitor removed the account during the answer."),
        Entry(code: "site_not_connected", status: "401", meaning: "An origin that is not approved sent chat."),
        Entry(code: "approval_needed", status: "403", meaning: "The page sent connect without a click from the visitor."),
        Entry(code: "site_declined", status: "403", meaning: "The visitor declined the origin."),
        Entry(code: "wallet_window_closed", status: "403", meaning: "The visitor closed the wallet's window before answering."),
        Entry(code: "wallet_stopped", status: "503", meaning: "The wallet's background or the TensorPass app stopped while the request was pending."),
        Entry(code: "answer_stopped", status: "499", meaning: "The visitor pressed Stop in the wallet, or switched the site off."),
        Entry(code: "wallet_updated", status: "410", meaning: "The wallet was updated or reloaded after the page opened."),
        Entry(code: "wallet_error", status: "502", meaning: "An error occurred inside the wallet."),
        Entry(code: "dictation_unavailable", status: "404", meaning: "The account in use has no transcription service."),
    ]

    public static func entry(for code: String) -> Entry? {
        entries.first { $0.code == code }
    }

    /// A short line a person can read for a failure, naming the code when the table knows it.
    public static func describe(_ failure: WalletFailure) -> String {
        if let code = failure.code, let entry = entry(for: code) {
            return "\(code): \(entry.meaning)"
        }
        if let code = failure.code {
            return "\(code): \(failure.message)"
        }
        return failure.message
    }
}
