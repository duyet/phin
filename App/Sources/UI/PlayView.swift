import PhinCore
import SwiftUI

struct PlayView: View {
    @Environment(\.words) private var say
    @Environment(GameModel.self) private var model
    @Environment(ArtStore.self) private var art
    @Environment(\.typeScale) private var typeScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsCleanTip = false
    /// Room that the status bar gives up when it hides. The buttons stay where they are.
    let topGap: CGFloat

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
                            .padding(.horizontal, 4)
                            .padding(.vertical, 10)
                            .frame(minHeight: cardRoom)
                            .transition(dropping)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.top, 6 + topGap)
            }
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                if showsCleanTip { tip }
                if model.canAdd {
                    if model.isOwnDrink { ownButtons }
                    TrayView()
                        .padding(.bottom, showsHint ? 0 : art.safeBottom)
                        .background(Theme.milk)
                        .transition(rising)
                }
                if showsHint { hint.transition(rising) }
            }
            .ignoresSafeArea(edges: .bottom)
        }
        .animation(.easeOut(duration: 0.3), value: model.canAdd)
        .animation(.easeOut(duration: 0.3), value: model.showsResult)
        .animation(.easeOut(duration: 0.25), value: model.isClean)
        .animation(.easeOut(duration: 0.25), value: showsCleanTip)
        .animation(.easeOut(duration: 0.3), value: model.hint.isEmpty)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        // VoiceOver does not see the picture change, so say what to do next and how it went.
        .onChange(of: spoken) {
            if !spoken.isEmpty { AccessibilityNotification.Announcement(AttributedString(spoken)).post() }
        }
        .onChange(of: model.showsResult) { announceResult() }
    }

    /// The hint, except in the drip, where it counts every drop and would never stop talking.
    private var spoken: String { model.step == .drip ? "" : model.hint }

    private func announceResult() {
        guard model.showsResult, let result = model.result else { return }
        var words: [String] = []
        if let stars = result.stars { words.append(say("%1 of 3 stars", "\(stars)")) }
        words.append(result.comment)
        if let unlocked = result.unlocked { words.append(say("New on the menu: %1", unlocked.name)) }
        AccessibilityNotification.Announcement(AttributedString(words.joined(separator: ". "))).post()
    }

    /// How the result card, the jars and the hint come in. With Reduce Motion they do not slide.
    private var dropping: AnyTransition { reduceMotion ? .opacity : AnyTransition.move(edge: .top).combined(with: .opacity) }
    private var rising: AnyTransition { reduceMotion ? .opacity : .move(edge: .bottom) }

    /// The paper between the buttons at the top and the colour behind the glass.
    private var cardRoom: CGFloat {
        guard let frame = art.frame else { return 0 }
        return max(0, frame.y(404) * frame.unit - art.safeTop - 6 - 46 * typeScale)
    }

    private var showsHint: Bool { !model.isClean && !model.hint.isEmpty }

    private var topBar: some View {
        HStack(alignment: .top, spacing: 8) {
            // The left half of the drip is dark.
            Button { model.leave() } label: { MarkLabel(shade: model.step == .drip ? Theme.light : Theme.ink, draw: etchBack) }
                .accessibilityLabel(say("Back to the menu"))
                .accessibilityIdentifier("back")
            Spacer(minLength: 0)
            if model.stage != nil, !model.showsResult { OrderSlip(drink: model.drink, regular: model.regular) }
            Spacer(minLength: 0)
            Button { hideControls() } label: { MarkLabel(draw: etchEye) }
                .accessibilityLabel(say("Clean view"))
                .accessibilityHint(say("Hides all text and buttons, for recording"))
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
                .accessibilityLabel(say("Show controls"))
                .accessibilityIdentifier("show-controls")
            }
            Spacer()
        }
    }

    private var tip: some View {
        Text(say("Tap the top right corner to bring the buttons back"))
            .typeset(.italic, 16)
            .foregroundStyle(Theme.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .paperFrame()
            .padding(.horizontal, 20)
            .padding(.bottom, art.safeBottom + 14)
            .allowsHitTesting(false)
            .transition(.opacity)
    }

    /// What to do now always stands on the dark bar at the foot.
    private var hint: some View {
        let height = (art.frame.map { ($0.vh - $0.bar) * $0.unit } ?? 92)
        return Text(model.hint)
            .typeset(.regular, 27)
            .foregroundStyle(Theme.light)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
            .frame(height: max(48, height - art.safeBottom))
            .padding(.bottom, art.safeBottom)
            .background(Theme.ink)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var ownButtons: some View {
        HStack(spacing: 14) {
            Button(say("Stir")) { model.finishOwnDrink(stir: true) }
                .buttonStyle(BlockButtonStyle(solid: false))
                .accessibilityIdentifier("own-stir")
            Button(say("Serve")) { model.finishOwnDrink(stir: false) }
                .buttonStyle(BlockButtonStyle())
                .accessibilityIdentifier("own-serve")
        }
        .frame(maxWidth: 350 * typeScale)
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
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
    @Environment(\.words) private var say
    @Environment(GameModel.self) private var model
    @GestureState private var isTouching = false
    @Environment(ArtStore.self) private var art

    var body: some View {
        // The picture changes on every frame, so it is kept apart from the element that
        // takes touches and speaks to VoiceOver: that one only changes with the hint.
        ZStack {
            StagePicture()
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            Color.clear
                .contentShape(Rectangle())
                .ignoresSafeArea()
                .gesture(touch)
                .onChange(of: isTouching) {
                    // Also runs when the system cancels the touch.
                    if !isTouching { model.stage?.release() }
                }
                .accessibilityElement()
                .accessibilityLabel(say("Phin and glass"))
                .accessibilityValue(model.step == .served ? say("Ready") : model.hint)
                .accessibilityHint(model.step == .served || model.step == .add ? "" : say("Double tap to do this step"))
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { model.stage?.help() }
                .accessibilityIdentifier("stage")
        }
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
            // A tap can be over before the view sees `isTouching` change, so end it here too.
            .onEnded { _ in model.stage?.release() }
    }
}

/// The ground, and the ink on a clear sheet over it. Only the ink is drawn on every frame.
private struct StagePicture: View {
    @Environment(GameModel.self) private var model
    @Environment(ArtStore.self) private var art

    var body: some View {
        if let stage = model.stage, let frame = art.frame {
            #if DEBUG
            if model.drawsAsBefore {
                PictureBefore(stage: stage, frame: frame, guides: !model.isClean)
            } else {
                sheets(stage, frame)
            }
            #else
            sheets(stage, frame)
            #endif
        }
    }

    private func sheets(_ stage: Stage, _ frame: StageFrame) -> some View {
        ZStack {
            GroundSheet(stage: stage, frame: frame, guides: !model.isClean)
            InkSheet(stage: stage, frame: frame, guides: !model.isClean)
        }
    }
}

private struct GroundSheet: View {
    @Environment(GameModel.self) private var model
    let stage: Stage
    let frame: StageFrame
    let guides: Bool

    var body: some View {
        // Capturing what it depends on draws the sheet again when that changes, and only then.
        let ground = model.ground
        Canvas(opaque: true) { context, _ in
            _ = ground
            #if DEBUG
            let start = Meter.now
            defer { Meter.shared.drewGround(since: start) }
            #endif
            drawGround(Pen(context), stage, frame, guides)
        }
    }
}

private struct InkSheet: View {
    @Environment(GameModel.self) private var model
    @Environment(ArtStore.self) private var art
    let stage: Stage
    let frame: StageFrame
    let guides: Bool

    var body: some View {
        let prints = art.prints
        // Capturing the count draws the sheet again on every frame.
        let tick = model.tick
        Canvas { context, _ in
            _ = tick
            #if DEBUG
            let start = Meter.now
            defer { Meter.shared.drewInk(since: start) }
            #endif
            drawInk(Pen(context, prints: prints), stage, frame, guides)
        }
    }
}

#if DEBUG
/// One sheet for everything, on a clock of its own. Only for -compareDrawing.
private struct PictureBefore: View {
    @Environment(ArtStore.self) private var art
    let stage: Stage
    let frame: StageFrame
    let guides: Bool

    var body: some View {
        let prints = art.prints
        TimelineView(.animation(minimumInterval: 1 / 60)) { timeline in
            let date = timeline.date
            Canvas(opaque: true) { context, _ in
                _ = date
                let start = Meter.now
                defer { Meter.shared.drewInk(since: start) }
                drawStageBefore(Pen(context, prints: prints), stage, frame, guides)
            }
        }
    }
}
#endif

/// What the customer asked for.
private struct OrderSlip: View {
    @Environment(\.words) private var say
    @Environment(\.dynamicTypeSize) private var textSize
    let drink: Drink?
    let regular: Regular?

    var body: some View {
        VStack(spacing: 2) {
            Text(drink?.name ?? say("Your own drink"))
                .typeset(.bold, 19)
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let regular {
                Text("\(regular.name): \(say(regular.asks))")
                    .typeset(.italic, 15)
                    .foregroundStyle(Theme.copper)
                    .multilineTextAlignment(.center)
                    .lineLimit(textSize.isAccessibilitySize ? 2 : 1)
                    .minimumScaleFactor(0.7)
            }
            if let drink {
                HStack(spacing: 0) {
                    ForEach(drink.ingredients, id: \.self) { ingredient in
                        JarIcon(ingredient: ingredient, size: 0.56)
                    }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 7)
        .paperFrame()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var label: String {
        guard let drink else { return say("Your own drink") }
        let recipe = drink.ingredients.map { say($0.name).lowercased() }.formatted(.list(type: .and).locale(say.locale))
        let order = say("Order: %1, with %2", drink.name, recipe)
        guard let regular else { return order }
        return say("For %1. %2", regular.name, say(regular.asks)) + " " + order
    }
}

/// An ingredient as a small engraving, 64 points square at full size.
struct JarIcon: View {
    let ingredient: Ingredient
    let size: CGFloat

    var body: some View {
        Engraved(width: 64 * size, height: 64 * size, size: size) { etchJar($0, ingredient) }
    }
}

/// Jars to tap once the coffee is ready, in ruled cells.
private struct TrayView: View {
    @Environment(\.words) private var say
    @Environment(GameModel.self) private var model
    @Environment(ArtStore.self) private var art
    @Environment(\.typeScale) private var typeScale

    var body: some View {
        let jars = model.tray
        let screen = art.frame.map { $0.vw * $0.unit } ?? 390
        let cell = clamp(screen / CGFloat(jars.count), 75 * typeScale, 128 * typeScale)
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(jars, id: \.self) { jar in
                    jarButton(jar, width: cell)
                        .overlay(alignment: .leading) {
                            if jar != jars.first { Theme.ink.frame(width: 1) }
                        }
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .defaultScrollAnchor(cell * CGFloat(jars.count) > screen + 1 ? .leading : .center)
        .frame(height: (model.isClean ? 78 : ArtStore.trayHeight) * typeScale)
        .background(Theme.milk)
        .overlay(alignment: .top) { Rule() }
    }

    private func jarButton(_ jar: Ingredient, width: CGFloat) -> some View {
        let used = model.added.contains(jar)
        return Button { model.add(jar) } label: {
            VStack(spacing: 0) {
                JarIcon(ingredient: jar, size: 0.94)
                if !model.isClean {
                    Text(say(jar.name))
                        .typeset(.regular, 15, grows: false, leading: 0.06)
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .frame(height: 42 * typeScale, alignment: .top)
                }
            }
            .opacity(used ? 0.35 : 1)
            .frame(width: width)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(used)
        .accessibilityLabel(say(jar.name))
        .accessibilityValue(used ? say("Added") : "")
        .accessibilityIdentifier("jar-\(jar.rawValue)")
    }
}

private struct ResultCard: View {
    @Environment(\.words) private var say
    @Environment(GameModel.self) private var model
    @Environment(\.typeScale) private var typeScale
    let result: GameModel.Result

    var body: some View {
        VStack(spacing: 10) {
            Text(model.drink?.name ?? say("Your own drink"))
                .typeset(.bold, 30)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            if let stars = result.stars { Stars(count: stars, radius: 19) }
            Text(result.comment)
                .typeset(.regular, 17)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if result.sealed {
                HStack(spacing: 8) {
                    GoldSeal(radius: 13)
                    Text(say("A gold seal, for a perfect cup"))
                        .typeset(.bold, 17)
                        .foregroundStyle(Theme.copper)
                }
                .accessibilityElement(children: .combine)
            }
            if result.stamped {
                Text(say("Cup of the day. Your calendar is stamped."))
                    .typeset(.italic, 16)
                    .multilineTextAlignment(.center)
            }
            if let unlocked = result.unlocked {
                Text(say("New on the menu: %1", unlocked.name))
                    .typeset(.bold, 17)
                    .foregroundStyle(Theme.copper)
                    .multilineTextAlignment(.center)
            }
            if result.completes {
                Text(say("Every drink, every star. The menu is yours."))
                    .typeset(.bold, 17)
                    .foregroundStyle(Theme.copper)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 14) {
                Button(say("Again")) { model.again() }
                    .buttonStyle(BlockButtonStyle(solid: false))
                    .accessibilityIdentifier("again")
                if model.isOwnDrink {
                    Button(say("Menu")) { model.leave() }
                        .buttonStyle(BlockButtonStyle())
                } else {
                    Button(say("Next order")) { model.nextOrder() }
                        .buttonStyle(BlockButtonStyle())
                        .accessibilityIdentifier("next")
                }
            }
            .padding(.top, 2)
        }
        .foregroundStyle(Theme.ink)
        .padding(14)
        .frame(maxWidth: 350 * typeScale)
        .paperFrame()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("result")
    }
}
