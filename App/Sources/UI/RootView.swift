import SwiftUI

struct RootView: View {
    @Environment(GameModel.self) private var model
    @Environment(ArtStore.self) private var art
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GeometryReader { geometry in
            let insets = geometry.safeAreaInsets
            let size = CGSize(
                width: geometry.size.width + insets.leading + insets.trailing,
                height: geometry.size.height + insets.top + insets.bottom
            )
            ZStack {
                Theme.paper.ignoresSafeArea()
                if art.frame != nil {
                    if model.stage == nil {
                        MenuView()
                            .transition(.opacity)
                    } else {
                        PlayView(topGap: max(0, art.safeTop - insets.top))
                            .transition(.opacity)
                    }
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: model.stage == nil)
            .task(id: size) {
                await art.prepare(size: size, safeTop: insets.top, safeBottom: insets.bottom, scale: displayScale, next: model.progress.nextDrink)
            }
        }
        .environment(\.typeScale, art.typeScale)
        .environment(\.words, model.say)
        .environment(\.locale, model.say.locale)
        .preferredColorScheme(.light)
        // The clock is black, and the left half of the drip is dark.
        .statusBarHidden(model.isClean || (model.stage != nil && model.step == .drip))
        .persistentSystemOverlays(model.isClean ? .hidden : .automatic)
        .onChange(of: reduceMotion, initial: true) { model.reduceMotion = reduceMotion }
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .active { model.resume() } else { model.pause() }
        }
    }
}
