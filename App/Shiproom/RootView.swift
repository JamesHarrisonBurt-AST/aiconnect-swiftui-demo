import SwiftUI
import ShiproomCore

enum AppSection: String, CaseIterable, Identifiable, Hashable {
    case review = "Review"
    case lab = "Protocol lab"
    case connect = "How it connects"
    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .review: return "checklist"
        case .lab: return "point.3.connected.trianglepath.dotted"
        case .connect: return "safari"
        }
    }
}

struct RootView: View {
    @State var model: WorkspaceModel
    @State private var lab = ProtocolLabModel()
    @State private var section: AppSection? = .review
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        Group {
            if sizeClass == .regular {
                NavigationSplitView {
                    List(AppSection.allCases, selection: $section) { item in
                        Label(item.rawValue, systemImage: item.symbol).tag(item)
                    }
                    .navigationTitle("Shiproom")
                    .scrollContentBackground(.hidden)
                    .background(Palette.background)
                } detail: {
                    NavigationStack { detail(section ?? .review) }
                }
            } else {
                TabView {
                    ForEach(AppSection.allCases) { item in
                        NavigationStack { detail(item) }
                            .tabItem { Label(item.rawValue, systemImage: item.symbol) }
                    }
                }
            }
        }
        .tint(Palette.accent)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func detail(_ section: AppSection) -> some View {
        switch section {
        case .review: ReviewView(model: model)
        case .lab: ProtocolLabView(model: lab)
        case .connect: ConnectionView()
        }
    }
}
