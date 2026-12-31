import SwiftUI
import ShiproomCore

@main
struct ShiproomApp: App {
    var body: some Scene {
        WindowGroup {
            RootView(model: WorkspaceModel(notes: ReviewNotes(store: KeychainSecretStore())))
        }
    }
}
