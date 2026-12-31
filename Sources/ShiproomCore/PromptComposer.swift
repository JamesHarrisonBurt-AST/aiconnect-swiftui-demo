// Builds the question a person takes to the AI Connect workspace from a scenario, the checklist and a private note.

import Foundation

public enum PromptComposer {
    /// The scenario question, followed by the checklist items still open and the note when there is one.
    public static func prompt(for scenario: Scenario, checklist: Checklist, note: String = "") -> String {
        var parts = [scenario.question]
        let open = checklist.openItems(in: scenario)
        if open.isEmpty {
            parts.append("My local checklist for this review is complete.")
        } else {
            parts.append("My local checklist still has these open items: " + open.joined(separator: "; ") + ".")
        }
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            parts.append("Note from me: " + trimmed)
        }
        return parts.joined(separator: "\n\n")
    }
}
