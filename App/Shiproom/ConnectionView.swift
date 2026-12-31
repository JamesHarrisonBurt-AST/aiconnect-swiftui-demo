import SwiftUI
import ShiproomCore

struct ConnectionView: View {
    private let steps: [(String, String)] = [
        ("Install the TensorPass app", "On an iPhone or iPad, AI Wallet comes with the TensorPass app, which adds it to Safari and has a browser of its own."),
        ("Allow AI Wallet in Safari", "In Safari's extension settings, allow AI Wallet on the sites you use."),
        ("Connect an AI account", "Add your own ChatGPT, Claude, Gemini, Grok or OpenRouter account, or an API key, in AI Wallet."),
        ("Open the workspace from Review", "Shiproom opens the workspace page in your browser, with your prompt as a draft. Approve the site when AI Wallet asks."),
        ("Read the tool trace", "The workspace shows each read-only tool call the model makes about the fictional release."),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Card(title: "How it connects") {
                    Text("AI Connect runs in the browser").font(.title2.bold())
                    Text("AI Wallet places window.aiwallet in browser pages. A native app cannot reach it, so Shiproom prepares the review and hands off to the workspace page, where AI Connect and AI Wallet do the rest. Shiproom never sees an AI account or key.")
                        .foregroundStyle(Palette.secondary)
                }
                Card(title: "Path of a question") {
                    flowRow("Shiproom (native)", "Scenario, checklist, private note, prompt", "iphone")
                    arrow
                    flowRow("Browser", "Workspace page with AI Connect Web Components", "safari")
                    arrow
                    flowRow("AI Wallet", "Sends the request with your own account", "wallet.pass")
                    arrow
                    flowRow("Your AI provider", "Answers, and asks for the page's read-only tools", "sparkles")
                }
                Card(title: "Setup") {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.headline)
                                .frame(width: 30, height: 30)
                                .background(Palette.raised, in: Circle())
                                .foregroundStyle(Palette.accent)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(step.0).font(.headline)
                                Text(step.1).font(.subheadline).foregroundStyle(Palette.secondary)
                            }
                        }
                    }
                    Link(destination: WorkspaceModel.tensorPassAppStoreURL) {
                        Label("Get the TensorPass app", systemImage: "arrow.down.app")
                    }
                    .buttonStyle(.bordered)
                    Link(destination: WorkspaceModel.workspaceURL) {
                        Label("Open the workspace", systemImage: "safari")
                    }
                    .buttonStyle(.bordered)
                }
                Card(title: "Draft hand-off") {
                    Text("The prompt rides in the address fragment as #aiconnect-draft=, the form AI Connect uses when another browser hands a page to Safari. The fragment stays in the browser, and the page leaves a draft for you to send. A prompt whose encoded form is longer than 4,096 characters is not carried, and Shiproom asks you to copy it instead.")
                        .foregroundStyle(Palette.secondary)
                }
            }
            .padding(20)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle("How it connects")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var arrow: some View {
        Image(systemName: "arrow.down").foregroundStyle(Palette.secondary).padding(.leading, 8)
    }

    private func flowRow(_ title: String, _ detail: String, _ symbol: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).frame(width: 28).foregroundStyle(Palette.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(Palette.secondary)
            }
        }
    }
}
