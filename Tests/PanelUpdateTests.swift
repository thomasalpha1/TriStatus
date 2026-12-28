import AppKit
import SwiftUI

@MainActor private final class PanelPermission { var value = WiFiPermission.authorized }

@main struct PanelUpdateTests {
    @MainActor static func settle(_ host: NSView) {
        _ = RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.005))
        host.layoutSubtreeIfNeeded()
        _ = host.fittingSize
    }
    @MainActor static func main() {
        NSApplication.shared.setActivationPolicy(.accessory)
        // Synthetic state; never start system providers or invoke an audio action.
        let permission = PanelPermission()
        let wifiName = WiFiNameState(reader: { "Synthetic SSID" }, permissionProvider: { permission.value })
        let domain = "local.TriStatus.PanelTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }
        let preferences = AppPreferences(defaults: defaults)
        preferences.language = .english
        let state = SystemState(wifiName: wifiName, preferences: preferences)
        state.battery = BatterySnapshot(percent: 80, charging: false, externalPower: true)
        state.network = NetworkSnapshot(kind: .wifi)
        state.audio.defaultID = 1
        state.audio.devices = [AudioDeviceSnapshot(id: 1, name: "Synthetic output", transport: 0x626c746e, alive: true, eligible: true)]
        state.audio.volume = 0.3; state.audio.muted = false
        state.audio.volumeWritable = true; state.audio.muteWritable = true
        let host = NSHostingView(rootView: PanelView(state: state))
        host.frame = CGRect(x: 0, y: 0, width: 340, height: 380)
        for _ in 0..<20 { settle(host) }
        // Allow the initial SwiftUI layout and its first publication to settle.
        state.audio.volume = 0.31
        for _ in 0..<10 { settle(host) }
        let before = PanelUpdateEvidence.sections
        for i in 0..<30 {
            state.audio.volume = Float(i + 1) / 32
            settle(host)
        }
        for _ in 0..<10 { state.objectWillChange.send(); settle(host) }
        let after = PanelUpdateEvidence.sections
        FileHandle.standardOutput.write(Data("UI counters before=\(before) after=\(after)\n".utf8))
        assert(after["Panel"] == before["Panel"], "Audio must not invalidate the root scroll/material content, even when Equatable children skip body")
        assert((before["Battery"] ?? 0) > 0 && (before["Network"] ?? 0) > 0)
        assert(after["Battery"] == before["Battery"], "Audio must not re-evaluate the battery text subtree")
        assert(after["Network"] == before["Network"], "Audio must not re-evaluate the network text subtree")
        assert((after["Volume"] ?? 0) > (before["Volume"] ?? 0), "Volume must keep updating")
        let stableOverview = PanelUpdateEvidence.sections["Panel"]
        state.battery = state.battery
        state.network = state.network
        state.setAvailableHeight(380)
        settle(host)
        assert(PanelUpdateEvidence.sections["Panel"] == stableOverview, "Unchanged recovery snapshots must not invalidate overview")
        state.battery.percent = 79; settle(host)
        assert(PanelUpdateEvidence.sections["Battery"]! > after["Battery"]!)
        assert(PanelUpdateEvidence.sections["Panel"]! > after["Panel"]!, "Real battery changes must still reach the overview")
        state.network.kind = .ethernet; settle(host)
        assert(PanelUpdateEvidence.sections["Network"]! > after["Network"]!)
        state.network.kind = .wifi; settle(host)
        let beforeSSID = PanelUpdateEvidence.sections["Network"]!
        wifiName.setContext(visible: true, isWiFi: true)
        for _ in 0..<20 { settle(host) }
        assert(wifiName.ssid == "Synthetic SSID")
        assert(PanelUpdateEvidence.sections["Network"]! > beforeSSID, "SSID observation must stay live behind the boundary")
        state.panel(open: true)
        for _ in 0..<20 { settle(host) }
        let beforeGestures = PanelUpdateEvidence.sections
        for _ in 0..<3 {
            state.setVolumeGestureActive(true)
            for i in 0..<10 { state.audio.volume = Float(i + 1) / 12; settle(host) }
            state.setVolumeGestureActive(false); settle(host)
        }
        assert(PanelUpdateEvidence.sections["Battery"] == beforeGestures["Battery"])
        assert(PanelUpdateEvidence.sections["Network"] == beforeGestures["Network"])
        assert(PanelUpdateEvidence.sections["Panel"] == beforeGestures["Panel"])
        let beforeLanguage = PanelUpdateEvidence.sections
        preferences.language = .simplifiedChinese
        for _ in 0..<10 { settle(host) }
        assert(PanelUpdateEvidence.sections["Battery"]! > beforeLanguage["Battery"]!, "Environment language must bypass the Equatable boundary")
        assert(PanelUpdateEvidence.sections["Network"]! > beforeLanguage["Network"]!)
        let localized = PanelUpdateEvidence.sections
        for _ in 0..<10 { state.audio.volume = 0.5; settle(host) }
        assert(PanelUpdateEvidence.sections["Panel"] == localized["Panel"])
        assert(PanelUpdateEvidence.sections["Battery"] == localized["Battery"])
        assert(PanelUpdateEvidence.sections["Network"] == localized["Network"])
        state.setAvailableHeight(300); settle(host)
        assert(state.overview.height == 300 && host.fittingSize.height == 300, "Screen-height changes must remain live")
        state.setVolumeGestureActive(true)
        assert(state.volumeGestureActive)
        state.panel(open: false)
        assert(!state.volumeGestureActive, "Closing mid-drag must clear the visual gesture state")
        for _ in 0..<10 { state.panel(open: true); settle(host); state.panel(open: false); settle(host) }
        assert(wifiName.ssid == nil && !wifiName.loading, "Panel close clears the current name and loading state")
        permission.value = .denied; wifiName.refreshAuthorization()
        assert(wifiName.ssid == nil && !wifiName.permission.canRead)
        state.panel(open: true)
        for _ in 0..<10 { settle(host) }
        assert(wifiName.ssid == nil, "Denied access keeps the name empty without requesting authorization")
        assert(state.network.kind == .wifi, "Permission denial does not hide basic connection status")
        permission.value = .authorized; wifiName.refreshAuthorization()
        for _ in 0..<20 { settle(host) }
        assert(wifiName.ssid == "Synthetic SSID")
        state.panel(open: false)
        assert(wifiName.ssid == nil && !wifiName.loading)
        // Closing Settings must release the hosting controller and its content.
        for _ in 0..<10 {
            weak var weakHost: NSViewController?
            autoreleasepool {
                let controller = NSHostingController(rootView: AppLocalizedView(preferences: preferences) {
                    SettingsView(preferences: preferences, showHelp: {})
                })
                weakHost = controller
                let window = NSWindow(contentViewController: controller)
                window.isReleasedWhenClosed = false
                let view = controller.view
                view.frame = CGRect(x: 0, y: 0, width: 460, height: 330)
                for _ in 0..<10 { settle(view) }
                let size = controller.sizeThatFits(in: NSSize(width: 460, height: 900))
                assert(size.width == 460 && size.height <= 330, "Bilingual Settings remains bounded")
                window.contentViewController = nil
                window.close()
            }
            for _ in 0..<10 { _ = RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.005)) }
            assert(weakHost == nil, "Closing Settings must release Settings subscriptions")
        }
        wifiName.stop()
        assert(state.userAudioActionCount == 0)
        print("PASS: 10 Settings host releases; synthetic audio/gesture updates preserve the root, Battery and Network; live language/SSID/data/height changes still update; current SSID clears on close and safely degrades with fake denial")
    }
}
