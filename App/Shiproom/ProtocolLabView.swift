import SwiftUI
import ShiproomCore

struct ProtocolLabView: View {
    @Bindable var model: ProtocolLabModel
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Card(title: "Protocol lab") {
                    Text("The page's side of an AI Connect conversation")
                        .font(.title2.bold())
                    Text("This lab runs ShiproomCore's conversation loop against a scripted stand-in wallet. It is not AI Wallet and calls no model: every answer is written in the scenario. It shows the messages, streamed events, tool calls and failures of the wallet protocol.")
                        .foregroundStyle(Palette.secondary)
                }
                if sizeClass == .regular {
                    HStack(alignment: .top, spacing: 20) {
                        VStack(spacing: 20) {
                            scenarioCard
                            questionCard
                        }
                        .frame(maxWidth: 340)
                        VStack(spacing: 20) {
                            timelineCard
                            answerCard
                        }
                    }
                } else {
                    scenarioCard
                    questionCard
                    timelineCard
                    answerCard
                }
                failureTable
            }
            .padding(20)
            .frame(maxWidth: 1100)
            .frame(maxWidth: .infinity)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle("Protocol lab")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var scenarioCard: some View {
        Card(title: "Scenario") {
            ForEach(model.scenarios) { scenario in
                let isSelected = scenario.id == model.selectedID
                Button {
                    model.select(scenario.id)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(scenario.title).font(.headline)
                            Spacer()
                            if isSelected { Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.accent) }
                        }
                        Text(scenario.summary).font(.subheadline).foregroundStyle(Palette.secondary)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(isSelected ? Palette.raised : Color.clear, in: RoundedRectangle(cornerRadius: 12))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private var questionCard: some View {
        Card(title: "Question") {
            Text(model.selected.question)
            Button {
                model.isRunning ? model.cancel() : model.run()
            } label: {
                Label(model.isRunning ? "Stop" : "Run conversation", systemImage: model.isRunning ? "stop.fill" : "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(Palette.background)
        }
    }

    private var timelineCard: some View {
        Card(title: "Timeline") {
            if model.entries.isEmpty {
                Text(model.isRunning ? "Running…" : "Run a scenario to see each protocol step.")
                    .foregroundStyle(Palette.secondary)
            }
            ForEach(model.entries) { entry in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: symbol(entry.kind))
                        .foregroundStyle(color(entry.kind))
                        .frame(width: 22)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(entry.title).font(.subheadline.weight(.semibold))
                        Text(entry.detail)
                            .font(.system(.footnote, design: .monospaced))
                            .foregroundStyle(Palette.secondary)
                            .textSelection(.enabled)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var answerCard: some View {
        Card(title: "Streamed answer") {
            Text(model.streamedText.isEmpty ? "No text streamed." : model.streamedText)
                .foregroundStyle(model.streamedText.isEmpty ? Palette.secondary : .primary)
                .textSelection(.enabled)
            if let outcome = model.outcome {
                Label(outcome, systemImage: "info.circle").font(.footnote).foregroundStyle(Palette.secondary)
            }
        }
    }

    private var failureTable: some View {
        Card(title: "Wallet failure codes") {
            Text("From the error table of the wallet protocol.")
                .font(.footnote).foregroundStyle(Palette.secondary)
            ForEach(WalletFailureCatalog.entries) { entry in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(entry.code).font(.system(.subheadline, design: .monospaced).weight(.semibold))
                        Spacer()
                        Text(entry.status).font(.caption).foregroundStyle(Palette.secondary)
                    }
                    Text(entry.meaning).font(.footnote).foregroundStyle(Palette.secondary)
                }
                .padding(.vertical, 4)
                Divider().overlay(Palette.raised)
            }
        }
    }

    private func symbol(_ kind: LabEntry.Kind) -> String {
        switch kind {
        case .status: return "link"
        case .start: return "play.circle"
        case .text: return "text.alignleft"
        case .toolCall: return "wrench.and.screwdriver"
        case .toolResult: return "arrow.turn.down.left"
        case .toolFailure: return "exclamationmark.triangle"
        case .finished: return "checkmark.circle"
        case .failure: return "xmark.octagon"
        }
    }

    private func color(_ kind: LabEntry.Kind) -> Color {
        switch kind {
        case .toolFailure, .failure: return Palette.danger
        case .finished: return Palette.accent
        default: return Palette.secondary
        }
    }
}
