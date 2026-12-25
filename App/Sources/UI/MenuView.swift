import PhinCore
import SwiftUI

struct MenuView: View {
    @Environment(GameModel.self) private var model
    @Environment(ArtStore.self) private var art
    @State private var showsSettings = false

    private let columns = [GridItem(.adaptive(minimum: 150, maximum: 220), spacing: 14)]

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                nextOrder
                modePicker
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(DrinkMenu.drinks) { drink in
                        DrinkCard(
                            drink: drink,
                            portrait: art.portraits[drink.id],
                            isUnlocked: model.progress.isUnlocked(drink),
                            stars: model.progress.bestStars(for: drink)
                        ) {
                            model.start(drink)
                        }
                    }
                }
                ownDrink
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 28)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background { backdrop }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .sheet(isPresented: $showsSettings) { SettingsView() }
    }

    private var backdrop: some View {
        ZStack {
            Theme.paper
            if let street = art.images["street"] {
                street.resizable().scaledToFill()
            }
            Theme.paper.opacity(0.35)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Phin")
                    .font(.system(size: 46, weight: .bold, design: .serif))
                    .accessibilityAddTraits(.isHeader)
                Text("Slow coffee, one drop at a time")
                    .font(.system(.subheadline, design: .serif))
            }
            .foregroundStyle(Theme.espresso)
            Spacer()
            Button { showsSettings = true } label: { RoundIcon(name: "gearshape.fill") }
                .accessibilityLabel("Settings")
        }
        .padding(.top, 10)
    }

    private var nextOrder: some View {
        let drink = model.progress.nextDrink
        return HStack(spacing: 14) {
            Portrait(image: art.portraits[drink.id])
                .frame(width: 84, height: 120)
            VStack(alignment: .leading, spacing: 6) {
                Text("Next order")
                    .font(.system(.caption, design: .serif).weight(.semibold))
                    .foregroundStyle(Theme.copper)
                Text(drink.name)
                    .font(.system(.title2, design: .serif).weight(.bold))
                    .foregroundStyle(Theme.espresso)
                Text(drink.english)
                    .font(.system(.footnote, design: .serif))
                    .foregroundStyle(Theme.cocoa)
                Button("Make it") { model.start(drink) }
                    .buttonStyle(FilledButtonStyle())
                    .accessibilityIdentifier("next-order")
                    .accessibilityLabel("Make \(drink.name)")
                    .padding(.top, 4)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var modePicker: some View {
        @Bindable var model = model
        return VStack(spacing: 8) {
            Picker("Mode", selection: $model.mode) {
                ForEach(GameModel.Mode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            Text(model.mode == .cafe ? "Follow the recipe and earn up to three stars." : "No scores. Just make coffee.")
                .font(.system(.footnote, design: .serif))
                .foregroundStyle(Theme.cocoa)
        }
        .card(padding: 12)
    }

    private var ownDrink: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Make your own")
                .font(.system(.title3, design: .serif).weight(.bold))
                .foregroundStyle(Theme.espresso)
            Text("All ten ingredients, no recipe.")
                .font(.system(.footnote, design: .serif))
                .foregroundStyle(Theme.cocoa)
            Button("Start a cup") { model.start(nil) }
                .buttonStyle(FilledButtonStyle(color: Theme.leaf))
                .accessibilityIdentifier("own-drink")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

private struct Portrait: View {
    let image: Image?

    var body: some View {
        if let image {
            image.resizable().scaledToFit().accessibilityHidden(true)
        } else {
            Color.clear
        }
    }
}

private struct DrinkCard: View {
    let drink: Drink
    let portrait: Image?
    let isUnlocked: Bool
    let stars: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Portrait(image: portrait)
                    .frame(height: 118)
                    .saturation(isUnlocked ? 1 : 0)
                    .opacity(isUnlocked ? 1 : 0.35)
                    .overlay {
                        if !isUnlocked {
                            Image(systemName: "lock.fill")
                                .font(.title2)
                                .foregroundStyle(Theme.cocoa)
                        }
                    }
                Text(drink.name)
                    .font(.system(.headline, design: .serif))
                    .foregroundStyle(Theme.espresso)
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
                    .minimumScaleFactor(0.8)
                Stars(count: stars)
                    .opacity(isUnlocked ? 1 : 0)
            }
            .frame(maxWidth: .infinity)
            .card(padding: 12)
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(drink.name), \(drink.english)")
        .accessibilityValue(isUnlocked ? "\(stars) of 3 stars" : "Locked. Make the drink before it to open it.")
        .accessibilityAction { if isUnlocked { action() } }
    }
}
