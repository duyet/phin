import SwiftUI

struct SettingsView: View {
    @Environment(GameModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var asksToReset = false

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            List {
                Section {
                    Toggle("Sound", isOn: $model.soundOn)
                    Toggle("Music", isOn: $model.musicOn)
                    Toggle("Haptics", isOn: $model.hapticsOn)
                    note("Sound follows the silent switch. The music waits while you play your own.")
                }
                .row()
                Section {
                    value("Cups made", model.progress.cups.formatted())
                    value("Stars", "\(model.progress.totalStars) of 36")
                    Button("Reset progress", role: .destructive) { asksToReset = true }
                        .foregroundStyle(Theme.copper)
                }
                .row()
                Section {
                    link("Privacy policy", Links.privacy)
                    link("Support", Links.support)
                    value("Version", version)
                    note("Phin has no ads, no accounts and no tracking. Your progress stays on this device.")
                }
                .row()
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background { Theme.paper.ignoresSafeArea() }
            .typeset(.regular, 19)
            .foregroundStyle(Theme.ink)
            .tint(Theme.leaf)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.paper, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Settings")
                        .typeset(.bold, 24, grows: false)
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Text("Done").typeset(.bold, 19, grows: false).foregroundStyle(Theme.ink)
                    }
                }
            }
            .confirmationDialog("Reset progress?", isPresented: $asksToReset, titleVisibility: .visible) {
                Button("Reset progress", role: .destructive) { model.resetProgress() }
            } message: {
                Text("This locks every drink but the first and removes your stars, seals, stamps and regulars. It cannot be undone.")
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
