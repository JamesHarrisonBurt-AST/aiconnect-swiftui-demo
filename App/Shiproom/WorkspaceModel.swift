// The view model of the review workspace: the chosen scenario, the checklist, the private note and the hand-off.

import Foundation
import Observation
import ShiproomCore

@MainActor
@Observable
final class WorkspaceModel {
    static let workspaceURL = URL(string: "https://jamesharrisonburt-ast.github.io/aiconnect-swiftui-demo/")!
    static let tensorPassAppStoreURL = URL(string: "https://apps.apple.com/app/tensorpass/id6840627315")!
    private static let checklistKey = "shiproom.checklist"

    var selectedID: String = Scenario.all[0].id
    private(set) var checklist: Checklist
    var note: String = ""
    var noteError: String?
    private(set) var noteSaved = false

    private let notes: ReviewNotes
    private let defaults: UserDefaults

    init(notes: ReviewNotes, defaults: UserDefaults = .standard) {
        self.notes = notes
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.checklistKey),
           let saved = try? JSONDecoder().decode(Checklist.self, from: data) {
            checklist = saved
        } else {
            checklist = Checklist()
        }
        loadNote()
    }

    var scenarios: [Scenario] { Scenario.all }

    var selected: Scenario {
        Scenario.all.first { $0.id == selectedID } ?? Scenario.all[0]
    }

    var prompt: String {
        PromptComposer.prompt(for: selected, checklist: checklist, note: note)
    }

    /// The workspace address, carrying the prompt as a draft when the AI Connect hand-over rules allow it.
    var handoffURL: URL {
        HandoffLink.workspace(Self.workspaceURL, draft: prompt)
    }

    var handoffCarriesDraft: Bool {
        HandoffLink.draft(in: handoffURL) != nil
    }

    func select(_ scenario: Scenario) {
        guard scenario.id != selectedID else { return }
        saveNote()
        selectedID = scenario.id
        loadNote()
    }

    func toggle(_ item: String) {
        checklist.toggle(item, in: selected)
        persistChecklist()
    }

    func resetChecklist() {
        checklist.reset(selected)
        persistChecklist()
    }

    func saveNote() {
        do {
            try notes.save(note, for: selected)
            noteError = nil
            noteSaved = true
        } catch {
            noteError = "The note could not be saved to the Keychain (\(error))."
        }
    }

    private func loadNote() {
        noteSaved = false
        do {
            note = try notes.note(for: selected)
            noteError = nil
        } catch {
            note = ""
            noteError = "The note could not be read from the Keychain (\(error))."
        }
    }

    private func persistChecklist() {
        if let data = try? JSONEncoder().encode(checklist) {
            defaults.set(data, forKey: Self.checklistKey)
        }
    }
}
