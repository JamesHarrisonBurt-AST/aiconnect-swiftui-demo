# Shiproom — release decisions, powered by your AI

**Independent SwiftUI + AI Connect engineering demo for iPhone and iPad.**

Shiproom turns a fictional product release into a small, reviewable decision workspace. Native SwiftUI provides scenario selection, local review checklists, reusable prompt templates and a browser handoff. The companion website runs TensorPass's real open-source AI Connect Web Components SDK, exposing three bounded, read-only tools to the connected model and showing a live, redacted tool trace.

[Download the complete Xcode project (ZIP)](Shiproom_Xcode_Project.zip) · [Review the native SwiftUI source](ShiproomApp.swift) · [Review the tool layer](tools.mjs)

**Author:** James Harrison Burt · [GitHub profile](https://github.com/JamesHarrisonBurt-AST) · [App Store portfolio](https://apps.apple.com/us/developer/james-harrison-burt/id1578505380)

[Open the web demo](https://jamesharrisonburt-ast.github.io/aiconnect-swiftui-demo/) (requires GitHub Pages deployment and a supported AI account).

## Why this architecture

AI Connect is a browser SDK, not a native Swift framework. On iOS and iPadOS the TensorPass app supplies AI Wallet in supported browser environments. An arbitrary embedded WKWebView cannot directly assume Safari extension access. Shiproom uses an explicit external-browser handoff rather than inventing an undocumented native bridge. The SwiftUI app never handles an AI provider password or secret.

```
SwiftUI companion       HTTPS site + official SDK        AI Wallet / provider
Scenario + checklist ──> Browser chat ────────────────> Visitor-approved account
Copy prompt              ↓ listTools / callTool              ↓
Open external URL        Fictional release data <────── Model tool request
                         Redacted local tool trace
```

Only non-sensitive fictional release metrics are built into the website. There is no private backend, no payment action, no MCP endpoint pretending to exist and no fake assistant response. The model can recommend a release action but cannot perform one. This is an independent demo, not a TensorPass app or official integration.

## Reviewer walkthrough

1. Open the Xcode project, choose an iPhone or iPad simulator, and run the Shiproom scheme.
2. Choose Release readiness, Accessibility audit, or Progressive rollout. The native layout adapts to available width and Dynamic Type. Toggle local checklist items and copy a suggested prompt.
3. Tap **Open AI Connect workspace**. The app opens the web demo in the default browser. On Apple mobile devices, TensorPass documents using its AI Wallet for Safari or the TensorPass browser. Install/configure an AI account and approve the site as required.
4. Paste the prompt, or choose one of the web chat's built-in suggestions. The model can obtain the fictional facts using real AI Connect tool callbacks.
5. Inspect the tool trace. It lists only recognized tool names, outcomes and callback duration. Clear removes the in-memory trace. A blocked accessibility check and pending rollback drill should be identified from tool evidence.

No site key is committed. Wallet-connected chat is the intended path; free answers, site discovery and TensorPass web-account sign-in that require a site key are not configured. The public SDK is loaded at the pinned version 0.1.30 as documented in the upstream repository. If the CDN is unreachable, the page reports failure, not a fake connection. "SDK loaded" describes component registration, not AI account approval.

## Project map (inside the complete Xcode ZIP)

The public repository also exposes the SwiftUI file, browser sources and test file at its root for quick review. Download and extract the ZIP for the complete Xcode project with its shared scheme.

| Path | Responsibilities |
| --- | --- |
| `Shiproom/ShiproomApp.swift` | Native navigation, scenarios, independent checklist state, accessible adaptive layout, clipboard/share, browser launch failure and connection guide |
| `Shiproom.xcodeproj` | Universal iOS/iPadOS application and shared scheme |
| `docs/index.html` and `docs/styles.css` | Responsive engineering dashboard, real AI Connect web component, setup and privacy notes |
| `docs/workspace.mjs` | Pinned SDK loader, status/error handling, tool registration, bounded redacted trace |
| `docs/tools.mjs` | Three read-only tools, strict input validation and fictional release snapshot |
| `tests/tools.test.mjs` | Node's dependency-free test runner |

### Build

Requires Xcode 16+ on a Mac and the iOS 17 SDK or newer. The native UI targets iOS/iPadOS 17+. Actual Wallet support depends on the currently installed TensorPass version and supported browser/device requirements; follow its documentation.

```sh
unzip Shiproom_Xcode_Project.zip
cd Shiproom
open Shiproom.xcodeproj
xcodebuild -project Shiproom.xcodeproj -scheme Shiproom \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

To run on a physical iPhone/iPad, choose your development team under Signing & Capabilities, select the device, and build. No provider API key or secret configuration is necessary.

To serve the website locally for visual inspection, use a local static server:

```sh
python3 -m http.server 8080 --directory docs
```

Open http://localhost:8080. A wallet may require a supported origin, browser and explicit site approval. For public deployment, configure GitHub Pages to serve the main branch's root directory over HTTPS.

## Testing and review evidence

```sh
node --test tests/tools.test.mjs
node --check docs/workspace.mjs
```

Run `node --test tools.test.mjs` at the public repository root or the command above inside the extracted project.

Eight automated tests passed in the available Node.js environment: tool schemas, sample metrics, filtering, all checks, rollback options, rejection of unexpected/malformed inputs, redacted trace and observer failure isolation. JavaScript entry-point syntax also checked.

**Verification limits:** The creation environment does not provide Xcode, an Apple simulator, a connected AI Wallet, or signed iOS hardware. The native app's compile, device behavior and live model/wallet round-trip therefore require verification on a Mac and a supported browser/device. The sample metrics describe fictional data, not measured application performance. No claims of native SDK support or upstream contributions are made.

## Security and accessibility

- No provider credentials in the Swift source, no native credential collection, and no app server. The AI Wallet flow keeps credentials in that wallet; web account flows have their own storage and token characteristics described in upstream documentation.
- Only the user explicitly invokes the browser or copies a prompt. No prompt is passed in a URL; the native checklist is in memory and never sent.
- Tool definitions specify strict argument schemas; implementation independently rejects unknown tools, unknown fields, missing fields and invalid enum values. Tools cannot write files, deploy, charge money or mutate a service. The trace is bounded and records no arguments or prompts.
- Native Dynamic Type, selected-state labels, descriptive accessibility labels, responsive two-column layout, and semantic web landmarks; real-device VoiceOver and accessibility testing remain follow-up work.

## Sources and design notes

- [TensorPass AI Connect](https://github.com/tensorpass/aiconnect) — upstream SDK and Web Components tool source interface.
- [AI Connect documentation](https://tensorpass.app/docs) and [wallet setup](https://tensorpass.app/wallet).
- [Site keys](https://github.com/tensorpass/aiconnect#the-site-key) and [account configuration](https://tensorpass.app/docs/providers/web-accounts).
- Third-party SDK is distributed under Apache-2.0. TensorPass, AI Connect and AI Wallet are TensorPass marks; the project uses them only to identify the SDK. Shiproom's original code is provided for candidate review.

## Next engineering milestones

1. Run Xcode build and a two-device smoke test (iPhone and iPad, rotation and Dynamic Type).
2. Verify a wallet-connected Safari session, actual provider-streamed response and model tool calls; capture a short demonstration and note the OS/app SDK versions.
3. Explore a production architecture with a site key, authenticated MCP tools, origin-specific policy and explicit approval for any write operation — out of scope for this read-only demo.
