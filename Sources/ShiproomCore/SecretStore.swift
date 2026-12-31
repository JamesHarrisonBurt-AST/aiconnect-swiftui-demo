// Storage for text a person writes that should not sit in plain preferences, such as their private review notes.
// The app keeps it in the Keychain; tests and previews use the in-memory store.

import Foundation

public protocol SecretStore: Sendable {
    func read(_ key: String) throws -> String?
    func write(_ value: String, for key: String) throws
    func delete(_ key: String) throws
}

public enum SecretStoreError: Error, Equatable {
    case unexpectedStatus(Int)
    case invalidData
}

/// A store held in memory, for tests and SwiftUI previews.
public final class InMemorySecretStore: SecretStore, @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: String] = [:]

    public init() {}

    public func read(_ key: String) throws -> String? {
        lock.lock(); defer { lock.unlock() }
        return values[key]
    }

    public func write(_ value: String, for key: String) throws {
        lock.lock(); defer { lock.unlock() }
        values[key] = value
    }

    public func delete(_ key: String) throws {
        lock.lock(); defer { lock.unlock() }
        values[key] = nil
    }
}

/// The private review note of each scenario, kept through a `SecretStore`.
public struct ReviewNotes: Sendable {
    public static let keyPrefix = "review-note."
    private let store: SecretStore

    public init(store: SecretStore) {
        self.store = store
    }

    public func note(for scenario: Scenario) throws -> String {
        try store.read(Self.keyPrefix + scenario.id) ?? ""
    }

    /// Saves the note, or removes it when it is empty after trimming.
    public func save(_ note: String, for scenario: Scenario) throws {
        let key = Self.keyPrefix + scenario.id
        if note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            try store.delete(key)
        } else {
            try store.write(note, for: key)
        }
    }
}
