// Documentation-only renderer: actual views, synthetic data, no system providers.
import AppKit
import SwiftUI

@main struct PanelPreview {
    @MainActor static func settle(_ view: NSView) {
        for _ in 0..<30 {
            _ = RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.01))
            view.layoutSubtreeIfNeeded()
        }
    }
    @MainActor static func save(_ view: NSView, to url: URL) throws {
        view.layoutSubtreeIfNeeded()
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            fatalError("Unable to allocate preview bitmap")
        }
        view.cacheDisplay(in: view.bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else {
            fatalError("Unable to encode preview")
        }
        try data.write(to: url)
    }
    @MainActor static func main() throws {
        guard CommandLine.arguments.count == 2 else { fatalError("Provide output directory") }
        let out = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        NSApplication.shared.setActivationPolicy(.accessory)
        NSApp.appearance = NSAppearance(named: .aqua)
        let domain = "local.TriStatus.DocumentationPreview.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }
        let preferences = AppPreferences(defaults: defaults)
        let wifi = WiFiNameState(reader: { "Example Wi-Fi" }, permissionProvider: { .authorized })
        let state = SystemState(wifiName: wifi, preferences: preferences)
        state.battery = BatterySnapshot(percent: 76, charging: false, externalPower: false)
        state.network = NetworkSnapshot(kind: .wifi)
        state.audio.defaultID = 1
        state.audio.devices = [
            AudioDeviceSnapshot(id: 1, name: "MacBook Pro Speakers", transport: 0x626c746e, alive: true, eligible: true),
            AudioDeviceSnapshot(id: 2, name: "AirPods Pro", transport: 0x626c7565, alive: true, eligible: true)
        ]
        state.audio.volume = 0.5; state.audio.muted = false
        state.audio.volumeWritable = true; state.audio.muteWritable = true
        state.audio.outputSwitchWritable = true
        state.setAvailableHeight(420)
        wifi.setContext(visible: true, isWiFi: true)
        for (language, name) in [(AppLanguage.english, "en"), (.simplifiedChinese, "zh-CN")] {
            preferences.language = language
            let content = NSHostingController(rootView: PanelView(state: state))
            let panel = StatusPanel(content: content)
            panel.window.setContentSize(NSSize(width: 340, height: 420))
            let view = panel.window.contentView!
            settle(view)
            try save(view, to: out.appendingPathComponent("panel-\(name).png"))
            panel.window.contentViewController = nil
            panel.window.close()
            let settings = NSHostingController(rootView: AppLocalizedView(preferences: preferences) {
                SettingsView(preferences: preferences, showHelp: {})
            })
            let window = NSWindow(contentViewController: settings)
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 460, height: 230))
            settle(settings.view)
            try save(settings.view, to: out.appendingPathComponent("settings-\(name).png"))
            window.contentViewController = nil
            window.close()
        }
        wifi.stop()
        precondition(state.userAudioActionCount == 0)
        print("PREVIEW PASS: actual views, labeled demo data, no providers or real audio writes")
    }
}
