// Developer-only native Settings GUI. Synthetic state and an isolated defaults suite;
// never starts providers and links only ReadOnlyAudioBackend, not the HAL writer.
import AppKit
import SwiftUI

@MainActor final class SettingsHarness: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let domain = "local.TriStatus.Phase3GUIHarness.Preferences"
    var preferences: AppPreferences!
    var window: NSWindow!
    var help: NSWindow?
    func applicationDidFinishLaunching(_ notification: Notification) {
        let defaults = UserDefaults(suiteName: domain)!
        defaults.removePersistentDomain(forName: domain)
        preferences = AppPreferences(defaults: defaults)
        preferences.language = .english
        let content = AppLocalizedView(preferences: preferences) {
            SettingsView(preferences: self.preferences, showHelp: { [weak self] in self?.showHelp() })
        }
        window = makeWindow(content, title: "Settings Test — Synthetic state only")
        window.delegate = self
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
    func makeWindow<V: View>(_ view: V, title: String) -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = title; window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false; window.center()
        return window
    }
    func showHelp() {
        if help == nil { help = makeWindow(AppLocalizedView(preferences: preferences) { HelpView() }, title: "Help Test") }
        help?.makeKeyAndOrderFront(nil)
    }
    func windowWillClose(_ notification: Notification) {
        help?.close(); help = nil
        window.contentViewController = nil
        UserDefaults(suiteName: domain)?.removePersistentDomain(forName: domain)
        NSApp.terminate(nil)
    }
}
@main struct Phase3GUIHarness {
    @MainActor static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = SettingsHarness()
        app.delegate = delegate
        app.run()
        withExtendedLifetime(delegate) {}
    }
}
