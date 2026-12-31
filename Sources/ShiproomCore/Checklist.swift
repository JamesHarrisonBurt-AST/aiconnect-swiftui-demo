// The review checklist of each scenario. Items are keyed by scenario and item, so two scenarios never share a tick.

import Foundation

public struct Checklist: Equatable, Sendable, Codable {
    public private(set) var completed: Set<String>

    public init(completed: Set<String> = []) {
        self.completed = completed
    }

    static func key(_ scenario: Scenario, _ item: String) -> String { scenario.id + ":" + item }

    public func isDone(_ item: String, in scenario: Scenario) -> Bool {
        completed.contains(Self.key(scenario, item))
    }

    public mutating func toggle(_ item: String, in scenario: Scenario) {
        guard scenario.checks.contains(item) else { return }
        let key = Self.key(scenario, item)
        if completed.contains(key) {
            completed.remove(key)
        } else {
            completed.insert(key)
        }
    }

    public mutating func reset(_ scenario: Scenario) {
        for item in scenario.checks {
            completed.remove(Self.key(scenario, item))
        }
    }

    public func doneCount(in scenario: Scenario) -> Int {
        scenario.checks.filter { isDone($0, in: scenario) }.count
    }

    public func openItems(in scenario: Scenario) -> [String] {
        scenario.checks.filter { !isDone($0, in: scenario) }
    }

    public func progress(in scenario: Scenario) -> Double {
        scenario.checks.isEmpty ? 0 : Double(doneCount(in: scenario)) / Double(scenario.checks.count)
    }
}
