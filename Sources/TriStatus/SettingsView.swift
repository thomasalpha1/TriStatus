import SwiftUI

struct AppLocalizedView<Content: View>: View {
    @ObservedObject var preferences: AppPreferences
    @ViewBuilder let content: () -> Content
    var body: some View {
        content().environment(\.appStrings, AppStrings(language: preferences.language))
            .environment(\.locale, Locale(identifier: preferences.language.resolved()))
    }
}

struct SettingsView: View {
    let showHelp: () -> Void
    @ObservedObject private var preferences: AppPreferences
    @Environment(\.appStrings) private var strings
    @State private var confirmingReset = false
    init(preferences: AppPreferences, showHelp: @escaping () -> Void) {
        self.preferences = preferences; self.showHelp = showHelp
    }
    var body: some View {
        Form {
            Section(strings.text("Menu Bar Icon")) {
                Toggle(strings.text("Color volume dots blue for Bluetooth audio"), isOn: $preferences.colorBluetooth)
            }
            Section(strings.text("Language")) {
                Picker(strings.text("Language"), selection: $preferences.language) {
                    Text(strings.text("Follow System")).tag(AppLanguage.system)
                    Text("简体中文").tag(AppLanguage.simplifiedChinese)
                    Text("English").tag(AppLanguage.english)
                }
                Text(strings.text("Changes apply immediately. Other system languages use English."))
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Section {
                HStack {
                    Button(strings.text("Help…"), action: showHelp)
                    Spacer()
                    Button(strings.text("Reset All Settings…")) { confirmingReset = true }
                }
            }
        }.formStyle(.grouped).frame(width: 460, height: 330)
        .alert(strings.text("Reset all TriStatus settings?"), isPresented: $confirmingReset) {
            Button(strings.text("Cancel"), role: .cancel) { }
            Button(strings.text("Reset"), role: .destructive) { preferences.reset() }
        } message: {
            Text(strings.text("Restore language and Bluetooth dot color. System audio, connections and permissions stay unchanged."))
        }
    }
}

struct AboutView: View {
    @Environment(\.appStrings) private var strings
    var body: some View {
        VStack(spacing: 12) {
            Text("TriStatus").font(.title2.weight(.semibold))
            Text(strings.text("Version 0.5 · Phase 4B"))
            Text(strings.text("Battery, network and volume in your menu bar."))
            Text(strings.text("Audio changes apply only when you use the controls.")).foregroundStyle(.secondary)
        }.multilineTextAlignment(.center).padding(28).frame(width: 400)
    }
}

struct HelpView: View {
    @Environment(\.appStrings) private var strings
    private let sections = ["Reading the Icon", "Audio Controls", "Wi-Fi Name & Privacy", "Restore Defaults", "Quit & Uninstall"]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(sections, id: \.self) { title in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(strings.text(title)).font(.headline)
                        Text(strings.text(title + ".body")).font(.callout).textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }.padding(24).frame(maxWidth: .infinity, alignment: .leading)
        }.frame(width: 440, height: 460)
    }
}
