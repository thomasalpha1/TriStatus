import AppKit

enum SystemSettingsTarget { case battery, wifi, sound, network, location }

enum SystemSettings {
    @MainActor static func open(_ destination: SystemSettingsTarget) -> String? {
        let pane: String
        let fallback: String
        switch destination {
        case .battery: pane = "com.apple.preference.battery"; fallback = "System Settings → Battery"
        case .wifi: pane = "com.apple.wifi-settings-extension"; fallback = "System Settings → Wi-Fi"
        case .sound: pane = "com.apple.Sound-Settings.extension"; fallback = "System Settings → Sound"
        case .network: pane = "com.apple.preference.network"; fallback = "System Settings → Network"
        case .location: pane = "com.apple.preference.security?Privacy_LocationServices"; fallback = "System Settings → Privacy & Security → Location Services"
        }
        guard let url = URL(string: "x-apple.systempreferences:" + pane), NSWorkspace.shared.open(url) else {
            return "Open \(fallback)."
        }
        return nil
    }
}
