import PhinCore
import SwiftUI

struct MenuView: View {
    @Environment(GameModel.self) private var model
    @Environment(\.words) private var say
    @Environment(ArtStore.self) private var art
    @Environment(\.typeScale) private var typeScale
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var showsSettings = false
    /// The locked drink that was tapped last. Its glass says how to open it.
    @State private var lockedTap: String?

    /// Words keep to a column in the middle of a wide screen.
    private static let columnWidth: CGFloat = 800
    private static let margin: CGFloat = 20

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let column = min(width, Self.columnWidth)
            ScrollView {
                VStack(spacing: 0) {
                    header.frame(width: column)
                    nextOrder(width: width, column: column)
                    VStack(spacing: 0) {
                        today
                        modePicker
                        drinks(columns: column > 600 ? 4 : 2)
                        ownDrink
                    }
                    .padding(.horizontal, Self.margin)
                    .frame(width: column)
                    .padding(.bottom, 28)
                }
                .frame(width: width)
            }
            .scrollIndicators(.hidden)
        }
        .background { Theme.paper.ignoresSafeArea() }
        .foregroundStyle(Theme.ink)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .sheet(isPresented: $showsSettings) { SettingsView().environment(\.typeScale, 1) }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Phin")
                    .typeset(.bold, 58)
                    .accessibilityAddTraits(.isHeader)
                Text(model.progress.isComplete ? say("Every drink, every star") : say("Slow coffee, one drop at a time"))
                    .typeset(.italic, 17)
            }
            Spacer()
            Button { showsSettings = true } label: { MarkLabel(draw: etchCog) }
                .accessibilityLabel(say("Settings"))
        }
        .padding(.horizontal, Self.margin)
        .padding(.bottom, 16)
    }

    /// The next order on a block of colour, with its glass half on the block.
    private func nextOrder(width: CGFloat, column: CGFloat) -> some View {
        let drink = model.nextDrink
        let side = (width - column) / 2
        // The axis of the glass, where the block ends.
        let axis = width - side - 98 * typeScale
        return VStack(alignment: .leading, spacing: 0) {
            Text(say("Next order"))
                .typeset(.italic, 17)
            Text(drink.name)
                .typeset(.bold, 33, leading: 0.08)
                .minimumScaleFactor(0.7)
            Text(say(drink.english))
                .typeset(.regular, 16)
                .padding(.top, 4)
            Spacer(minLength: 14)
            Button(say("Make it")) { model.start(drink) }
                .buttonStyle(BlockButtonStyle())
                .disabled(!art.isReady)
                .accessibilityIdentifier("next-order")
                .accessibilityLabel(say("Make %1", drink.name))
                .frame(width: 164 * typeScale)
        }
        .frame(width: 176 * typeScale, alignment: .leading)
        .padding(.vertical, 18)
        .frame(minHeight: 258 * typeScale)
        .padding(.leading, side + Self.margin)
        .frame(width: width, alignment: .leading)
        .background {
            ZStack(alignment: .topLeading) {
                GridPaper(step: 14 * typeScale)
                Theme.milk.frame(width: axis)
                if let hero = art.heroes[drink.id] {
                    let box = ArtStore.heroBox
                    hero.resizable()
                        .frame(width: box.width * typeScale, height: box.height * typeScale)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .offset(x: axis + box.minX * typeScale, y: 12 * typeScale)
                        .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.4), value: art.heroes.isEmpty)
            .frame(width: width, alignment: .leading)
            .clipped()
            .accessibilityHidden(true)
        }
        .overlay(alignment: .top) { Rule() }
        .overlay(alignment: .bottom) { Rule() }
        .task(id: drink.id) { art.makeHero(for: drink) }
    }

    /// The cup of the day and whoever is at the door. Both wait until the player knows the way.
    @ViewBuilder
    private var today: some View {
        let day = model.today
        if let drink = model.progress.cupOfTheDay(day) {
            let done = model.progress.days.contains(day)
            errand(
                title: say("Cup of the day"),
                name: done ? say("Stamped for today") : drink.name,
                words: stampWords,
                button: done ? nil : say("Make it"),
                id: "daily"
            ) { model.start(drink) }
        }
        if let visit = model.progress.visitor {
            errand(
                title: say("%1 is at the door", visit.regular.name),
                name: visit.drink.name,
                words: "“\(say(visit.regular.asks))”",
                button: say("Serve"),
                id: "visitor"
            ) { model.start(visit.drink, for: visit.regular) }
        }
    }

    private var stampWords: String {
        let count = model.progress.days.count
        if count == 0 { return say("Make it for a stamp.") }
        return count == 1 ? say("1 stamp so far") : say("%1 stamps so far", "\(count)")
    }

    private func errand(title: String, name: String, words: String, button: String?, id: String, action: @escaping () -> Void) -> some View {
        // With very large text there is no room beside the words, so the button goes under them.
        let large = textSize.isAccessibilitySize
        let layout = large
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        return layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).typeset(.italic, 16)
                Text(name).typeset(.bold, 22).minimumScaleFactor(0.7).lineLimit(large ? nil : 1)
                Text(words).typeset(.regular, 16).foregroundStyle(Theme.soft)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let button {
                Button(button, action: action)
                    .buttonStyle(BlockButtonStyle(solid: false))
                    .disabled(!art.isReady)
                    .accessibilityIdentifier(id)
                    .accessibilityLabel("\(button): \(name)")
                    .frame(width: large ? nil : 112 * typeScale)
            } else {
                GoldSeal(radius: 15).accessibilityHidden(true)
            }
        }
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) { Rule() }
    }

    private var modePicker: some View {
        @Bindable var model = model
        return VStack(alignment: .leading, spacing: 10) {
            BlockPicker(
                label: say("Mode"),
                options: [(GameModel.Mode.cafe, say("Café")), (.relaxed, say("Relaxed"))],
                choice: $model.mode
            )
            Text(model.mode == .cafe ? say("Follow the recipe and earn up to three stars.") : say("No scores. Just make coffee."))
                .typeset(.regular, 16)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 20)
        .padding(.bottom, 14)
    }

    /// The menu, ruled like a printed table.
    private func drinks(columns count: Int) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: count), spacing: 0) {
            ForEach(Array(DrinkMenu.drinks.enumerated()), id: \.element.id) { index, drink in
                DrinkCell(
                    drink: drink,
                    portrait: art.portraits[drink.id],
                    isUnlocked: model.progress.isUnlocked(drink),
                    stars: model.progress.bestStars(for: drink),
                    isSealed: model.progress.hasSeal(drink),
                    explainsLock: lockedTap == drink.id
                ) {
                    if !model.progress.isUnlocked(drink) {
                        lockedTap = lockedTap == drink.id ? nil : drink.id
                    } else if art.isReady {
                        model.start(drink)
                    }
                }
                .overlay(alignment: .top) { Rule() }
                .overlay(alignment: .leading) {
                    if index % count != 0 { Theme.ink.frame(width: Theme.rule) }
                }
            }
        }
    }

    private var ownDrink: some View {
        VStack(alignment: .leading, spacing: 6) {
            Rule()
            HStack(alignment: .center, spacing: 8) {
                Text(say("Make your own"))
                    .typeset(.bold, 26)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                JarIcon(ingredient: .condensedMilk, size: 0.56)
                JarIcon(ingredient: .ice, size: 0.56)
            }
            .padding(.top, 12)
            Text(say("All ten ingredients, no recipe."))
                .typeset(.regular, 16)
            Button(say("Start a cup")) { model.start(nil) }
                .buttonStyle(BlockButtonStyle(solid: false))
                .disabled(!art.isReady)
                .accessibilityIdentifier("own-drink")
                .frame(maxWidth: 360 * typeScale)
                .padding(.top, 10)
        }
    }
}

/// A drink is only the outline of a glass until it opens.
private struct DrinkCell: View {
    @Environment(\.typeScale) private var typeScale
    @Environment(\.words) private var say
    let drink: Drink
    let portrait: Image?
    let isUnlocked: Bool
    let stars: Int
    let isSealed: Bool
    let explainsLock: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                glass
                    .frame(maxWidth: .infinity)
                    .overlay {
                        if !isUnlocked, explainsLock {
                            Text(howToOpen)
                                .typeset(.italic, 17, leading: 0.1)
                                .foregroundStyle(Theme.ink)
                                .multilineTextAlignment(.center)
                                .minimumScaleFactor(0.5)
                                .padding(.horizontal, 10)
                                .transition(.opacity)
                        }
                    }
                    .animation(.easeOut(duration: 0.25), value: explainsLock)
                Text(drink.name)
                    .typeset(.bold, 17, leading: 0.1)
                    .foregroundStyle(isUnlocked ? Theme.ink : Theme.soft)
                    .opacity(isUnlocked ? 1 : Self.faded)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 4)
                Stars(count: stars)
                    .opacity(isUnlocked ? 1 : 0)
            }
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity)
            .overlay(alignment: .topTrailing) {
                if isSealed { GoldSeal().padding(10) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(drink.name), \(say(drink.english))")
        .accessibilityValue(state)
        .accessibilityAction { if isUnlocked { action() } }
    }

    private static let faded = 0.5
    private var howToOpen: String { say("Locked. Make the drink before it to open it.") }

    private var state: String {
        guard isUnlocked else { return howToOpen }
        return isSealed ? say("%1 of 3 stars, gold seal", "\(stars)") : say("%1 of 3 stars", "\(stars)")
    }

    private var glass: some View {
        let box = ArtStore.glassBox
        let size = ArtStore.menuSize
        let width = box.width * size
        let height = box.height * size
        return ZStack {
            if isUnlocked {
                if let portrait {
                    portrait.resizable().frame(width: width * typeScale, height: height * typeScale)
                        .transition(.opacity)
                }
            } else {
                Engraved(width: width, height: height, size: size) { ink in
                    ink.at(0, -(box.minY + box.height / 2), 1, 0)
                    etchGlass(ink, false)
                    ink.back()
                }
                .opacity(explainsLock ? 0.15 : Self.faded)
                Engraved(width: 40, height: 40, draw: etchLock)
                    .opacity(explainsLock ? 0 : Self.faded)
            }
        }
        .frame(width: width * typeScale, height: height * typeScale)
        .animation(.easeOut(duration: 0.4), value: portrait == nil)
        .padding(.top, 2)
        .background(alignment: .leading) {
            if isUnlocked {
                // From the edge of the cell to just left of the axis.
                Theme.leaf
                    .frame(width: 76 * typeScale, height: 142 * typeScale)
                    .offset(x: -37 * typeScale)
            }
        }
        .accessibilityHidden(true)
    }
}
