import SwiftUI

struct SettingsView: View {
    @Environment(GameModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var asksToReset = false

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            Form {
                Section {
                    Toggle("Sound", isOn: $model.soundOn)
                    Toggle("Haptics", isOn: $model.hapticsOn)
                } footer: {
                    Text("Sound follows the silent switch and plays along with your own music.")
                }
                Section {
                    LabeledContent("Cups made", value: model.progress.cups.formatted())
                    LabeledContent("Stars", value: "\(model.progress.totalStars) of 36")
                    Button("Reset progress", role: .destructive) { asksToReset = true }
                }
                Section {
                    Link("Privacy policy", destination: Links.privacy)
                    Link("Support", destination: Links.support)
                    LabeledContent("Version", value: version)
                } footer: {
                    Text("Phin has no ads, no accounts and no tracking. Your progress stays on this device.")
                }
            }
            .tint(Theme.leaf)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Reset progress?", isPresented: $asksToReset, titleVisibility: .visible) {
                Button("Reset progress", role: .destructive) { model.resetProgress() }
            } message: {
                Text("This locks every drink but the first and removes your stars. It cannot be undone.")
            }
        }
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        return info?["CFBundleShortVersionString"] as? String ?? ""
    }
}
