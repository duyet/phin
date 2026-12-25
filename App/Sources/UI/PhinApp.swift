import SwiftUI

@main
struct PhinApp: App {
    @State private var model = GameModel()
    @State private var art = ArtStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(art)
        }
    }
}
