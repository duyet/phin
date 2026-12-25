import PhinCore
import SwiftUI

struct SettingsView: View {
    @Environment(\.words) private var say
    @Environment(GameModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var asksToReset = false

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(say("Language"))
                        BlockPicker(
                            label: say("Language"),
                            options: Language.allCases.map { ($0, $0.name) },
                            choice: $model.language
                        )
                    }
                    .padding(.vertical, 6)
                }
                .row()
                Section {
                    Toggle(say("Sound"), isOn: $model.soundOn)
                    Toggle(say("Music"), isOn: $model.musicOn)
                    Toggle(say("Haptics"), isOn: $model.hapticsOn)
                    note(say("Sound follows the silent switch. The music waits while you play your own."))
                }
                .row()
                Section {
                    value(say("Cups made"), model.progress.cups.formatted(.number.locale(say.locale)))
                    value(say("Stars"), say("%1 of 36", "\(model.progress.totalStars)"))
                    Button(say("Reset progress"), role: .destructive) { asksToReset = true }
                        .foregroundStyle(Theme.copper)
                }
                .row()
                Section {
                    link(say("Privacy policy"), Links.privacy)
                    link(say("Support"), Links.support)
                    value(say("Version"), version)
                    note(say("Phin has no ads, no accounts and no tracking. Your progress stays on this device."))
                }
                .row()
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background { Theme.paper.ignoresSafeArea() }
            .typeset(.regular, 19)
            .foregroundStyle(Theme.ink)
            .tint(Theme.leaf)
            .navigationTitle(say("Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.paper, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(say("Settings"))
                        .typeset(.bold, 24, grows: false)
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Text(say("Done")).typeset(.bold, 19, grows: false).foregroundStyle(Theme.ink)
                    }
                }
            }
            .confirmationDialog(say("Reset progress?"), isPresented: $asksToReset, titleVisibility: .visible) {
                Button(say("Reset progress"), role: .destructive) { model.resetProgress() }
                Button(say("Cancel"), role: .cancel) {}
            } message: {
                Text(say("This locks every drink but the first and removes your stars, seals, stamps and regulars. It cannot be undone."))
            }
        }
    }

    private func value(_ name: String, _ words: String) -> some View {
        LabeledContent {
            Text(words).typeset(.bold, 19).foregroundStyle(Theme.ink)
        } label: {
            Text(name)
        }
    }

    private func link(_ name: String, _ address: URL) -> some View {
        Link(destination: address) { Text(name).underline() }
            .foregroundStyle(Theme.ink)
    }

    private func note(_ words: String) -> some View {
        Text(words)
            .typeset(.italic, 16)
            .padding(.bottom, 14)
            .listRowSeparator(.hidden, edges: .bottom)
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        return info?["CFBundleShortVersionString"] as? String ?? ""
    }
}

private extension View {
    func row() -> some View {
        listRowBackground(Theme.paper)
            .listRowSeparatorTint(Theme.ink)
    }
}
