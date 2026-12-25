import PhinCore
import SwiftUI

struct PlayView: View {
    @Environment(GameModel.self) private var model
    @State private var showsCleanTip = false

    var body: some View {
        ZStack {
            StageView()
            if model.isClean {
                cleanCorner
            } else {
                VStack(spacing: 0) {
                    topBar
                    if model.showsResult, let result = model.result {
                        ResultCard(result: result)
                            .padding(.top, 12)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
            }
            VStack(spacing: 10) {
                Spacer()
                if showsCleanTip { tip }
                if !model.isClean, !model.hint.isEmpty { hint }
                if model.canAdd {
                    if model.isOwnDrink { ownButtons }
                    TrayView()
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.bottom, 12)
        }
        .animation(.easeOut(duration: 0.3), value: model.canAdd)
        .animation(.easeOut(duration: 0.3), value: model.showsResult)
        .animation(.easeOut(duration: 0.25), value: model.isClean)
        .animation(.easeOut(duration: 0.25), value: showsCleanTip)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private var topBar: some View {
        HStack(alignment: .top, spacing: 10) {
            Button { model.leave() } label: { RoundIcon(name: "chevron.left") }
                .accessibilityLabel("Back to the menu")
                .accessibilityIdentifier("back")
            Spacer(minLength: 0)
            if model.stage != nil, !model.showsResult { OrderSlip(drink: model.drink) }
            Spacer(minLength: 0)
            Button { hideControls() } label: { RoundIcon(name: "eye.fill") }
                .accessibilityLabel("Clean view")
                .accessibilityHint("Hides all text and buttons, for recording")
                .accessibilityIdentifier("clean-view")
        }
    }

    /// In the clean view the top corner stays tappable, but nothing is drawn there.
    private var cleanCorner: some View {
        VStack {
            HStack {
                Spacer()
                Button { model.isClean = false } label: {
                    Color.clear.frame(width: 76, height: 64).contentShape(Rectangle())
                }
                .accessibilityLabel("Show controls")
                .accessibilityIdentifier("show-controls")
            }
            Spacer()
        }
    }

    private var tip: some View {
        Text("Tap the top right corner to bring the buttons back")
            .font(.system(.footnote, design: .serif))
            .foregroundStyle(Theme.cream)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Theme.espresso.opacity(0.7), in: Capsule())
            .allowsHitTesting(false)
            .transition(.opacity)
    }

    private var hint: some View {
        Text(model.hint)
            .font(.system(.title3, design: .serif).weight(.semibold))
            .foregroundStyle(Theme.cream)
            .multilineTextAlignment(.center)
            .shadow(color: Theme.espresso.opacity(0.8), radius: 5, y: 1)
            .padding(.horizontal, 24)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var ownButtons: some View {
        HStack(spacing: 12) {
            Button("Stir") { model.finishOwnDrink(stir: true) }
                .buttonStyle(FilledButtonStyle(color: Theme.leaf))
                .accessibilityIdentifier("own-stir")
            Button("Serve") { model.finishOwnDrink(stir: false) }
                .buttonStyle(FilledButtonStyle())
                .accessibilityIdentifier("own-serve")
        }
        .frame(maxWidth: 320)
        .padding(.horizontal, 16)
    }

    private func hideControls() {
        model.isClean = true
        showsCleanTip = true
        Task {
            try? await Task.sleep(for: .seconds(2.5))
            showsCleanTip = false
        }
    }
}

/// The animated table. One finger does everything.
private struct StageView: View {
    @Environment(GameModel.self) private var model
    @Environment(ArtStore.self) private var art
    @GestureState private var isTouching = false

    var body: some View {
        let stage = model.stage
        let frame = art.frame
        let images = art.images
        let guides = !model.isClean
        TimelineView(.animation) { timeline in
            // Capturing the date redraws the canvas on every frame.
            let date = timeline.date
            Canvas { context, _ in
                _ = date
                guard let stage, let frame else { return }
                drawStage(Pen(context, images: images), stage, frame, guides)
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .gesture(touch)
        .onChange(of: isTouching) {
            // Also runs when the system cancels the touch.
            if !isTouching { model.stage?.release() }
        }
        .accessibilityElement()
        .accessibilityLabel("Phin and glass")
        .accessibilityValue(model.step == .served ? "Ready" : model.hint)
        .accessibilityHint(model.step == .served || model.step == .add ? "" : "Double tap to do this step")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { model.stage?.help() }
        .accessibilityIdentifier("stage")
    }

    private var touch: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .updating($isTouching) { _, touching, _ in touching = true }
            .onChanged { value in
                guard let stage = model.stage, let frame = art.frame else { return }
                if !stage.pressing && value.translation == .zero {
                    stage.press(frame.stageX(value.location.x, stage), frame.stageY(value.location.y, stage))
                } else {
                    stage.drag(frame.stageX(value.location.x, stage), frame.stageY(value.location.y, stage))
                }
            }
    }
}

/// What the customer asked for.
private struct OrderSlip: View {
    let drink: Drink?

    var body: some View {
        VStack(spacing: 4) {
            Text(drink?.name ?? "Your own drink")
                .font(.system(.headline, design: .serif))
                .foregroundStyle(Theme.espresso)
            if let drink {
                HStack(spacing: 2) {
                    ForEach(drink.ingredients, id: \.self) { ingredient in
                        JarIcon(ingredient: ingredient, size: 30)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Theme.cream.opacity(0.94), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Theme.espresso.opacity(0.25), radius: 6, y: 3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var label: String {
        guard let drink else { return "Your own drink" }
        let recipe = drink.ingredients.map { $0.name.lowercased() }.formatted(.list(type: .and))
        return "Order: \(drink.name), with \(recipe)"
    }
}

private struct JarIcon: View {
    let ingredient: Ingredient
    let size: CGFloat

    var body: some View {
        Canvas { context, _ in
            let pen = Pen(context)
            pen.translate(size / 2, size / 2)
            pen.scale(size / 66, size / 66)
            drawJar(pen, ingredient)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Jars to tap once the coffee is ready.
private struct TrayView: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        let jars = model.tray
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(jars, id: \.self) { jar in
                    jarButton(jar)
                }
            }
            .padding(.horizontal, 12)
            .frame(maxHeight: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .defaultScrollAnchor(jars.count > 5 ? .leading : .center)
        .frame(height: model.isClean ? 78 : 100)
    }

    private func jarButton(_ jar: Ingredient) -> some View {
        let used = model.added.contains(jar)
        return Button { model.add(jar) } label: {
            VStack(spacing: 2) {
                JarIcon(ingredient: jar, size: 50)
                if !model.isClean {
                    Text(jar.name)
                        .font(.system(size: 11, weight: .semibold, design: .serif))
                        .foregroundStyle(Theme.espresso)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .frame(height: 28)
                }
            }
            .frame(width: 60)
            .padding(.vertical, 6)
            .padding(.horizontal, 2)
            .background(Theme.cream.opacity(0.92), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(used ? 0.45 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(used)
        .accessibilityLabel(jar.name)
        .accessibilityValue(used ? "Added" : "")
        .accessibilityIdentifier("jar-\(jar.rawValue)")
    }
}

private struct ResultCard: View {
    @Environment(GameModel.self) private var model
    let result: GameModel.Result

    var body: some View {
        VStack(spacing: 10) {
            Text(model.drink?.name ?? "Your own drink")
                .font(.system(.title2, design: .serif).weight(.bold))
                .foregroundStyle(Theme.espresso)
            if let stars = result.stars { Stars(count: stars, size: 28) }
            Text(result.comment)
                .font(.system(.subheadline, design: .serif))
                .foregroundStyle(Theme.cocoa)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let unlocked = result.unlocked {
                Text("New on the menu: \(unlocked.name)")
                    .font(.system(.subheadline, design: .serif).weight(.semibold))
                    .foregroundStyle(Theme.copper)
                    .multilineTextAlignment(.center)
            }
            HStack(spacing: 10) {
                Button("Again") { model.again() }
                    .buttonStyle(QuietButtonStyle())
                    .accessibilityIdentifier("again")
                if model.isOwnDrink {
                    Button("Menu") { model.leave() }
                        .buttonStyle(FilledButtonStyle())
                } else {
                    Button("Next order") { model.nextOrder() }
                        .buttonStyle(FilledButtonStyle())
                        .accessibilityIdentifier("next")
                }
            }
        }
        .frame(maxWidth: 380)
        .card()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("result")
    }
}
