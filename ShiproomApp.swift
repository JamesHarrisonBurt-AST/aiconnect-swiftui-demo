import SwiftUI
import UIKit
import Foundation

@main
struct ShiproomApp: App {
    var body: some Scene {
        WindowGroup { WorkspaceView() }
    }
}

private enum Palette {
    static let background = Color(red: 0.035, green: 0.065, blue: 0.105)
    static let surface = Color(red: 0.075, green: 0.12, blue: 0.18)
    static let accent = Color(red: 0.40, green: 0.93, blue: 0.77)
    static let secondary = Color(red: 0.68, green: 0.75, blue: 0.83)
}

struct Scenario: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let question: String
    let checks: [String]
    static let all: [Self] = [
        .init(id: "release", title: "Release readiness", subtitle: "Find the release blockers", icon: "checkmark.seal",
              question: "Use the release brief and checklist tools to recommend a go/no-go decision for the fictional Northstar release. Cite the outstanding checks and propose a rollout plan.",
              checks: ["Verify crash-free sessions", "Review unanswered accessibility checks", "Confirm rollback ownership"]),
        .init(id: "accessibility", title: "Accessibility audit", subtitle: "Make every interaction usable", icon: "accessibility",
              question: "Look up the fictional Northstar accessibility checklist. Prioritize incomplete checks, describe reproduction steps and propose acceptance criteria.",
              checks: ["VoiceOver focus order", "Dynamic Type at accessibility sizes", "Reduce Motion and contrast"]),
        .init(id: "rollout", title: "Progressive rollout", subtitle: "Compare deployment strategies", icon: "arrow.triangle.branch",
              question: "Compare the rollout options for fictional Northstar using the read-only rollout tool. Recommend a reversible strategy and explain explicit monitoring and rollback thresholds.",
              checks: ["Choose a reversible rollout", "Set measurable health gates", "Document recovery triggers"])
    ]
}

struct WorkspaceView: View {
    @Environment(\.openURL) private var openURL
    @State private var selected = Scenario.all[0]
    @State private var completed: Set<String> = []
    @State private var copied = false
    @State private var showSetup = false
    @State private var showError = false
    @Environment(\.dynamicTypeSize) private var typeSize
    private let website = URL(string: "https://jamesharrisonburt-ast.github.io/aiconnect-swiftui-demo/")!
    private let wallet = URL(string: "https://apps.apple.com/app/tensorpass/id6840627315")!
    private var total: Int { selected.checks.filter { completed.contains(selected.id + ":" + $0) }.count }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        masthead
                        if geo.size.width >= 780 && !typeSize.isAccessibilitySize {
                            HStack(alignment: .top, spacing: 22) {
                                scenarioPanel.frame(maxWidth: 320)
                                detailPanel.frame(maxWidth: .infinity)
                            }
                        } else {
                            scenarioPanel
                            detailPanel
                        }
                        boundaryPanel
                    }
                    .frame(maxWidth: 1080)
                    .padding(.horizontal, geo.size.width >= 780 ? 32 : 20)
                    .padding(.vertical, 24)
                    .frame(maxWidth: .infinity)
                }
            }
            .background(Palette.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Label("SHIPROOM", systemImage: "waveform.path.ecg")
                        .font(.caption.weight(.black)).foregroundStyle(Palette.accent)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSetup = true } label: {
                        Image(systemName: "questionmark.circle").font(.title3)
                    }
                    .accessibilityLabel("Connection guide")
                }
            }
            .toolbarBackground(Palette.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .sheet(isPresented: $showSetup) { setupSheet }
            .alert("Could not open the browser", isPresented: $showError) {
                Button("Copy demo address") { UIPasteboard.general.url = website }
                Button("Dismiss", role: .cancel) {}
            } message: { Text("Open the demo address in Safari with AI Wallet enabled.") }
        }
        .preferredColorScheme(.dark)
        .tint(Palette.accent)
    }

    private var masthead: some View {
        VStack(alignment: .leading, spacing: 11) {
            Label("ENGINEERING LAB", systemImage: "cpu")
                .font(.caption.weight(.semibold)).tracking(2)
                .foregroundStyle(Palette.accent)
            Text("Ship with\nconfidence.")
                .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                .tracking(-1).accessibilityAddTraits(.isHeader)
            Text("A native release-review workspace powered by your chosen AI account through AI Connect.")
                .font(.body).foregroundStyle(Palette.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill").foregroundStyle(Palette.accent)
                Text("No provider keys in the native app").font(.caption.weight(.medium))
            }
            .padding(10).background(Palette.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var scenarioPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Review scenarios").font(.title2.bold()).accessibilityAddTraits(.isHeader)
            ForEach(Scenario.all) { item in
                Button {
                    selected = item
                    copied = false
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: item.icon)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                            .frame(width: 38, height: 38)
                            .background(Palette.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title).font(.headline)
                            Text(item.subtitle).font(.caption).foregroundStyle(Palette.secondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: selected == item ? "checkmark.circle.fill" : "chevron.right")
                            .font(.subheadline).foregroundStyle(selected == item ? Palette.accent : Palette.secondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16))
                    .overlay { RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(selected == item ? Palette.accent : Color.white.opacity(0.07), lineWidth: 1) }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected == item ? .isSelected : [])
            }
        }
    }

    private var detailPanel: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("NORTHSTAR / SAMPLE RELEASE").font(.caption2.weight(.semibold)).tracking(1)
                        .foregroundStyle(Palette.accent)
                    Text(selected.title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                }
                Spacer()
                Image(systemName: selected.icon).font(.title).foregroundStyle(Palette.accent)
                    .accessibilityHidden(true)
            }
            Divider().overlay(Color.white.opacity(0.08))
            VStack(alignment: .leading, spacing: 10) {
                Text("Your review checklist").font(.headline)
                ProgressView(value: Double(total), total: Double(selected.checks.count))
                    .accessibilityLabel("Checklist progress")
                    .accessibilityValue("\(total) of \(selected.checks.count)")
                ForEach(selected.checks, id: \.self) { check in
                    let key = selected.id + ":" + check
                    Button {
                        if completed.contains(key) { completed.remove(key) } else { completed.insert(key) }
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Image(systemName: completed.contains(key) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(Palette.accent)
                            Text(check).font(.subheadline).multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(completed.contains(key) ? "Complete" : "Not complete")
                }
            }
            Divider()
            VStack(alignment: .leading, spacing: 10) {
                Text("Suggested prompt").font(.headline)
                Text(selected.question).font(.subheadline).foregroundStyle(Palette.secondary)
                    .textSelection(.enabled)
                Button {
                    UIPasteboard.general.string = selected.question
                    copied = true
                } label: {
                    Label(copied ? "Copied to clipboard" : "Copy prompt", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }.buttonStyle(.bordered)
                Button {
                    openURL(website) { accepted in
                        if !accepted { showError = true }
                    }
                } label: {
                    Label("Open AI Connect workspace", systemImage: "arrow.up.right")
                        .font(.headline)
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }.buttonStyle(.borderedProminent)
                    .tint(Palette.accent)
                    .foregroundStyle(Palette.background)
                Text("Opens your default browser. On iPhone and iPad, use Safari with AI Wallet enabled or TensorPass's browser. Paste the prompt into the chat.")
                    .font(.caption).foregroundStyle(Palette.secondary)
            }
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 24))
        .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.white.opacity(0.08), lineWidth: 1) }
    }

    private var boundaryPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Privacy by design", systemImage: "shield.lefthalf.filled").font(.headline)
                .foregroundStyle(Palette.accent)
            Text("The app never asks for an AI password or API key. The browser chat connects to your AI account; its tools only read fictional release data. Checklist changes remain in memory until you close the app.")
                .font(.subheadline).foregroundStyle(Palette.secondary)
            ShareLink(item: website) { Label("Share the demo URL", systemImage: "square.and.arrow.up") }
                .font(.subheadline.weight(.medium))
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    private var setupSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("Use your own AI").font(.largeTitle.bold())
                    Text("The native app and web workspace are independent. AI Connect runs in the browser, not in an unsupported embedded web view.")
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Install TensorPass from the App Store", systemImage: "1.circle.fill")
                        Link("Get TensorPass", destination: wallet)
                        Label("Enable AI Wallet in Safari and connect an AI account", systemImage: "2.circle.fill")
                        Label("Open the workspace in Safari, then follow the wallet approval flow", systemImage: "3.circle.fill")
                        Label("Choose a suggested prompt and inspect the read-only tool trace", systemImage: "4.circle.fill")
                    }.font(.body)
                    Text("A hosted site key is not included. Wallet availability and approved account access determine whether live answers are available. No simulated responses are presented as live results.")
                        .font(.footnote).foregroundStyle(Palette.secondary)
                }.padding(24).frame(maxWidth: .infinity, alignment: .leading)
            }.background(Palette.background)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showSetup = false } } }
        }.preferredColorScheme(.dark)
    }
}
