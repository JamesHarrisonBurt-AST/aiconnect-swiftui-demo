import SwiftUI
import UIKit
import ShiproomCore

struct ReviewView: View {
    @Bindable var model: WorkspaceModel
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.openURL) private var openURL
    @State private var copied = false
    @State private var openFailed = false

    private var twoColumns: Bool { sizeClass == .regular && !typeSize.isAccessibilitySize }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                if twoColumns {
                    HStack(alignment: .top, spacing: 20) {
                        VStack(spacing: 20) {
                            scenarioList
                            releaseSnapshot
                        }
                        .frame(maxWidth: 340)
                        VStack(spacing: 20) {
                            checklistCard
                            noteCard
                            promptCard
                        }
                    }
                } else {
                    scenarioList
                    checklistCard
                    noteCard
                    promptCard
                    releaseSnapshot
                }
            }
            .padding(20)
            .frame(maxWidth: 1100)
            .frame(maxWidth: .infinity)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle("Review")
        .navigationBarTitleDisplayMode(.inline)
        .alert("The browser could not be opened", isPresented: $openFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Copy the prompt and open the workspace address in Safari instead.")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("SHIPROOM", systemImage: "shippingbox")
                .font(.caption.weight(.black)).tracking(1.5)
                .foregroundStyle(Palette.accent)
            Text("Release decisions, with your own AI")
                .font(.largeTitle.bold())
            Text("Prepare a review of the fictional Northstar 2.4 release here, then continue in the AI Connect workspace in your browser.")
                .foregroundStyle(Palette.secondary)
        }
    }

    private var scenarioList: some View {
        Card(title: "Scenario") {
            ForEach(model.scenarios) { scenario in
                let isSelected = scenario.id == model.selectedID
                Button {
                    model.select(scenario)
                    copied = false
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: scenario.symbol)
                            .frame(width: 28)
                            .foregroundStyle(isSelected ? Palette.accent : Palette.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(scenario.title).font(.headline)
                            Text(scenario.subtitle).font(.subheadline).foregroundStyle(Palette.secondary)
                        }
                        Spacer()
                        if isSelected { Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.accent) }
                    }
                    .padding(12)
                    .background(isSelected ? Palette.raised : Color.clear, in: RoundedRectangle(cornerRadius: 12))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private var checklistCard: some View {
        let scenario = model.selected
        let done = model.checklist.doneCount(in: scenario)
        return Card(title: "Checklist") {
            HStack {
                Text("\(done) of \(scenario.checks.count) done").font(.headline)
                Spacer()
                if done > 0 {
                    Button("Reset") { model.resetChecklist() }.font(.subheadline)
                }
            }
            ProgressView(value: model.checklist.progress(in: scenario))
            ForEach(scenario.checks, id: \.self) { item in
                let isDone = model.checklist.isDone(item, in: scenario)
                Button {
                    model.toggle(item)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: isDone ? "checkmark.square.fill" : "square")
                            .foregroundStyle(isDone ? Palette.accent : Palette.secondary)
                        Text(item)
                            .strikethrough(isDone)
                            .foregroundStyle(isDone ? Palette.secondary : .primary)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(isDone ? "Done" : "Open")
            }
        }
    }

    private var noteCard: some View {
        Card(title: "Private note") {
            Text("Saved in the Keychain on this device, for this scenario.")
                .font(.footnote).foregroundStyle(Palette.secondary)
            TextEditor(text: $model.note)
                .frame(minHeight: 90)
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(Palette.raised, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityLabel("Private note")
            HStack {
                Button("Save note") { model.saveNote() }
                    .buttonStyle(.bordered)
                if let error = model.noteError {
                    Text(error).font(.footnote).foregroundStyle(Palette.danger)
                }
            }
        }
    }

    private var promptCard: some View {
        Card(title: "Prompt and hand-off") {
            Text(model.prompt)
                .font(.callout)
                .textSelection(.enabled)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.raised, in: RoundedRectangle(cornerRadius: 10))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { promptButtons }
                VStack(alignment: .leading, spacing: 12) { promptButtons }
            }
            Text(model.handoffCarriesDraft
                 ? "The workspace opens with this prompt as a draft in the question box (#aiconnect-draft). You send it yourself."
                 : "The prompt is too long to carry as a draft, so copy it and paste it in the workspace.")
                .font(.footnote).foregroundStyle(Palette.secondary)
        }
    }

    @ViewBuilder
    private var promptButtons: some View {
        Button {
            UIPasteboard.general.string = model.prompt
            copied = true
        } label: {
            Label(copied ? "Copied" : "Copy prompt", systemImage: copied ? "checkmark" : "doc.on.doc")
        }
        .buttonStyle(.bordered)

        Button {
            model.saveNote()
            openURL(model.handoffURL) { accepted in openFailed = !accepted }
        } label: {
            Label("Open AI Connect workspace", systemImage: "safari")
        }
        .buttonStyle(.borderedProminent)
        .foregroundStyle(Palette.background)

        ShareLink(item: model.prompt) { Label("Share", systemImage: "square.and.arrow.up") }
            .buttonStyle(.bordered)
    }

    private var releaseSnapshot: some View {
        let brief = ReleaseData.brief
        return Card(title: "Fictional release snapshot") {
            Text(brief.name).font(.title3.bold())
            metric("Crash-free sessions", String(format: "%.2f%%", brief.crashFreeSessions), "Target \(String(format: "%.2f%%", brief.crashFreeTarget))")
            metric("p95 launch", "\(brief.p95LaunchMs) ms", "Budget \(brief.launchTargetMs) ms")
            ForEach(ReleaseData.checks) { check in
                HStack {
                    Text(check.check).font(.subheadline)
                    Spacer()
                    Text(check.state.rawValue.capitalized)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(color(for: check.state).opacity(0.18), in: Capsule())
                        .foregroundStyle(color(for: check.state))
                }
            }
        }
    }

    private func metric(_ name: String, _ value: String, _ target: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(name).foregroundStyle(Palette.secondary)
            Spacer()
            VStack(alignment: .trailing) {
                Text(value).font(.headline)
                Text(target).font(.caption).foregroundStyle(Palette.secondary)
            }
        }
    }

    private func color(for state: CheckState) -> Color {
        switch state {
        case .pass: return Palette.accent
        case .blocked: return Palette.danger
        case .pending: return Palette.warning
        }
    }
}
