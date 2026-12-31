# Shiproom: release decisions, prepared natively and answered through AI Connect

[![CI](https://github.com/JamesHarrisonBurt-AST/aiconnect-swiftui-demo/actions/workflows/ci.yml/badge.svg)](https://github.com/JamesHarrisonBurt-AST/aiconnect-swiftui-demo/actions/workflows/ci.yml)

**A native SwiftUI app for iPhone and iPad, a Swift package for its core logic, and a browser workspace that runs TensorPass's open-source AI Connect SDK.**

Shiproom turns a fictional product release, Northstar 2.4, into a small review workspace. In the native app you pick a review scenario, tick a local checklist and write a private note. Shiproom builds a prompt from them and opens the browser workspace, where AI Connect lets the visitor's own AI account answer and call three read-only tools about the release. A protocol lab in the app shows how the page's side of an AI Connect conversation works, step by step.

This is an independent portfolio project. It is not a TensorPass product, and it is not affiliated with TensorPass.

## Features

**Native app (`App/`)**
- **Review**: three scenarios (release readiness, accessibility audit, progressive rollout), each with its own checklist. Ticks are kept per scenario and saved between launches. A snapshot of the fictional release shows its metrics and quality checks.
- **Private notes**: one note per scenario, stored in the Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`) and added to the prompt.
- **Prompt and hand-off**: the prompt combines the scenario question, the checklist items still open and the note. **Open AI Connect workspace** opens the workspace in the browser with the prompt as a draft (`#aiconnect-draft=`), following the rules AI Connect uses for that fragment. Copy and Share are there too.
- **Protocol lab**: runs the page's side of an AI Connect conversation against a scripted stand-in wallet, with five scenarios: a review with tool calls, a tool call the page rejects, a site that is not approved, an account out of credit, and an answer cut off mid-stream. A timeline shows `status`, `start` and `text` events, tool calls, tool results and failures, and a table lists the wallet protocol's failure codes.
- **How it connects**: explains where the native app stops and the browser, AI Wallet and the provider take over, with setup steps and links to the TensorPass app and the workspace.
- iPad and large layouts use a sidebar and two columns; iPhone uses tabs. The layout switches to one column at accessibility text sizes. Controls carry accessibility labels and values.

**Swift package (`Sources/ShiproomCore`)**
- Scenarios, checklist, prompt composer, and the hand-off link builder with `encodeURIComponent`-compatible encoding.
- Swift models of the wallet protocol: `WalletLink`, chat messages, tool calls and definitions, `ChatEvent`, `ChatResponse`, and the 29 failure codes of the protocol's error table.
- `ConversationRunner`, the page's loop: each `chat` call is one model call, the page runs the tool calls and calls `chat` again with a tool message for each call's id, until the model answers in text.
- `ReleaseTools`, the same three read-only tools as the web workspace (`tools.mjs`), with the same argument checks.
- `ScriptedWallet`, the stand-in wallet used by the lab and the tests. `SecretStore`, with an in-memory store for tests.
- 38 unit tests.

**Browser workspace (repository root)**
- A static page with `<aiconnect-chat>` from `@tensorpass/aiconnect-elements` 0.1.30, three read-only tools and a tool trace that records tool names, outcomes and durations, not arguments or conversation text. 8 Node tests cover the tools.

## How it uses AI Connect

AI Connect is a browser SDK. AI Wallet places `window.aiwallet` in pages opened in a browser: on an iPhone or iPad, Safari with AI Wallet from the TensorPass app, or the TensorPass app's own browser. A native app cannot reach the wallet, and the AI Connect README notes that a web view inside an iPhone or iPad app only gets the link to the TensorPass app. So Shiproom does not embed the chat or claim a native wallet connection. It prepares the review natively and hands off to the browser page, which loads AI Connect.

The draft hand-off follows `packages/core/src/handOverDraft.ts` in AI Connect: the question goes in the fragment as `#aiconnect-draft=`, which stays in the browser; a page that already has a fragment keeps it; and a question whose encoded form passes 4,096 characters is left behind whole. The visitor sends the draft.

The protocol lab is a model of the protocol, not a connection to AI Wallet. Its stand-in wallet answers from scripts and calls no model.

```mermaid
flowchart LR
    subgraph Native["Shiproom app (SwiftUI, MVVM)"]
        View["Review, Protocol lab,<br/>How it connects"]
        VM["WorkspaceModel,<br/>ProtocolLabModel"]
        KC["Keychain<br/>(private notes)"]
        View --> VM
        VM --> KC
    end
    subgraph Core["ShiproomCore (Swift package)"]
        Prompt["PromptComposer,<br/>Checklist"]
        Link["HandoffLink"]
        Loop["ConversationRunner,<br/>wallet protocol models"]
        Tools["ReleaseTools"]
        Script["ScriptedWallet<br/>(stand-in, no model)"]
        Loop --> Tools
        Loop --> Script
    end
    VM --> Prompt
    VM --> Link
    VM --> Loop
    Link -- "opens in browser,<br/>prompt as #aiconnect-draft=" --> Page["Workspace page<br/>aiconnect-chat + tools.mjs"]
    Page -- "window.aiwallet" --> Wallet["AI Wallet<br/>(TensorPass app on iPhone/iPad)"]
    Wallet --> Provider["Visitor's AI provider"]
```

## Architecture

- **MVVM**: SwiftUI views hold no logic. `WorkspaceModel` and `ProtocolLabModel` are `@MainActor @Observable` view models.
- **Package boundary**: everything that can be tested without UIKit or SwiftUI lives in `ShiproomCore`, which builds and tests on macOS and Linux. The app links it as a local package.
- **async/await**: the conversation loop and the wallet transport are asynchronous; the wallet is reached through the `WalletTransport` protocol, so the scripted wallet and test doubles are interchangeable.
- **Secrets**: the app stores no AI provider credential, because it never handles one. The only private text it keeps, the review notes, goes in the Keychain. The checklist, which holds no private text, is kept in `UserDefaults`.

| Path | Contents |
| --- | --- |
| `App/Shiproom.xcodeproj` | The iOS/iPadOS app project and shared scheme |
| `App/Shiproom/` | Views, view models, Keychain store |
| `Sources/ShiproomCore/` | Core logic |
| `Tests/ShiproomCoreTests/` | Unit tests |
| `index.html`, `styles.css`, `workspace.mjs`, `tools.mjs` | Browser workspace |
| `tools.test.mjs` | Node tests for the web tools |
| `.github/workflows/ci.yml` | CI |

## Setup

Requirements: Xcode 16 or later for the app (CI builds with Xcode 26.6), iOS/iPadOS 17 or later. The package also builds with Swift 6 on Linux.

```sh
git clone https://github.com/JamesHarrisonBurt-AST/aiconnect-swiftui-demo.git
cd aiconnect-swiftui-demo

# Package tests (macOS or Linux)
swift test

# App build
xcodebuild -project App/Shiproom.xcodeproj -scheme Shiproom \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build

# Web tool tests
node --test tools.test.mjs

# Serve the browser workspace locally
python3 -m http.server 8080
```

Or open `App/Shiproom.xcodeproj` in Xcode, choose an iPhone or iPad simulator and run the Shiproom scheme. To run on a device, choose your development team under Signing & Capabilities.

## Trying the AI Connect workspace

1. In the app, pick a scenario, tick checklist items and optionally save a note.
2. Tap **Open AI Connect workspace**. The app opens the workspace address in your default browser.
3. On iPhone and iPad, use Safari with AI Wallet from the TensorPass app, or the TensorPass browser. Connect your own AI account and approve the site when asked.
4. Send the draft, or paste the prompt, and watch the tool trace.

The workspace address is `https://jamesharrisonburt-ast.github.io/aiconnect-swiftui-demo/`. It is served only if GitHub Pages is enabled for this repository; at the time of writing it returns 404, so serve the repository root locally as shown above. No site key is included, so free answers and TensorPass web-account sign-in are not configured; the wallet-connected path is the intended one.

## Continuous integration

The CI workflow runs three jobs: `swift test` for the package on `macos-latest`, `xcodebuild` for the app on the iOS Simulator on `macos-latest`, and the Node tests for the web tools. The app build in CI proves that the app compiles; it does not run the app on a simulator or device, and the live AI Connect and AI Wallet flow has not been tested end to end from this repository.

## Why I built this

I build native iOS apps in SwiftUI, and I wanted to understand how AI Connect changes the economics of AI features: the visitor's own account answers, so the site carries no inference bill. I also wanted to be precise about what a native app can and cannot do with a browser wallet. Shiproom keeps the native work native, hands off to the browser where AI Connect runs, and uses the protocol lab to show the conversation loop, tool calls and failure codes that a page handles.

## Credits

- [TensorPass AI Connect](https://github.com/tensorpass/aiconnect), Apache-2.0, and the [wallet protocol](https://tensorpass.app/docs/protocol/wallet-provider).
- TensorPass, AI Connect and AI Wallet are TensorPass marks, used here only to identify the SDK.

Author: James Harrison Burt · [GitHub](https://github.com/JamesHarrisonBurt-AST) · [App Store portfolio](https://apps.apple.com/us/developer/james-harrison-burt/id1578505380)
