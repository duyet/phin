import SwiftUI

@main
struct PhinApp: App {
    @State private var model: GameModel
    @State private var art: ArtStore

    init() {
        #if DEBUG
        Meter.shared.launching()
        #endif
        _model = State(initialValue: GameModel())
        _art = State(initialValue: ArtStore())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(art)
        }
    }
}
