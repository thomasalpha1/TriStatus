import AppKit
import SwiftUI
import Combine

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let state = SystemState()
    private var statusItem: NSStatusItem?
    private var panel: StatusPanel?
    private var settingsWindow: NSWindow?
    private var aboutWindow: NSWindow?
    private var helpWindow: NSWindow?
    private var screenObserver: NSObjectProtocol?
    private var preferencesSubscription: AnyCancellable?
    private var appearanceObserver: NSKeyValueObservation?
    private var menuTracking = false
    private var terminating = false
    private var lastIconKey: StatusIcon.Key?
    private var lastStatusSummary: String?

    private func popoverGeometry() -> PopoverGeometry? {
        guard let button = statusItem?.button, let window = button.window, let screen = window.screen else { return nil }
        let hostingView = panel?.contentViewController.view
        let hostingScreenFrame = hostingView.flatMap { view in
            view.window?.convertToScreen(view.convert(view.bounds, to: nil))
        }
        return PopoverGeometry(buttonBounds: button.bounds,
            buttonScreenFrame: window.convertToScreen(button.convert(button.bounds, to: nil)),
            buttonIsFlipped: button.isFlipped, positioningRect: panel?.positioningRect ?? .zero,
            popoverScreenFrame: panel?.isShown == true ? panel?.window.frame : nil,
            screenFrame: screen.frame, screenVisibleFrame: screen.visibleFrame, backingScale: screen.backingScaleFactor,
            contentSize: panel?.contentSize, hostingBounds: hostingView?.bounds, hostingScreenFrame: hostingScreenFrame)
    }
    private func interfaceObservation(_ event: String) -> PopoverObservation {
        PopoverObservation(event: event, uptime: ProcessInfo.processInfo.systemUptime,
            shown: panel?.isShown ?? false, windowVisible: panel?.window.isVisible ?? false,
            windowKey: panel?.window.isKeyWindow ?? false,
            appActive: NSApp.isActive, menuTracking: menuTracking,
            settingsVisible: settingsWindow?.isVisible ?? false, aboutVisible: aboutWindow?.isVisible ?? false,
            geometry: popoverGeometry(), mouseMonitorCount: panel?.mouseMonitorCount ?? 0,
            scopedPanelObserverCount: panel?.scopedObserverCount ?? 0)
    }

    private func recordInterface(_ event: String) {
        #if DEBUG
        state.popoverEvidence.append(interfaceObservation(event))
        state.writeDiagnostics()
        #endif
    }
    func applicationDidBecomeActive(_ notification: Notification) { recordInterface("app.active") }
    func applicationDidResignActive(_ notification: Notification) {
        panel?.dismiss()
        recordInterface("app.inactive")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Launch Services also coalesces attempts to open this bundle again.
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "local.TriStatus")
        guard others.filter({ $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }).isEmpty else {
            NSApp.terminate(nil); return
        }
        NSApp.setActivationPolicy(.accessory)
        let item = NSStatusBar.system.statusItem(withLength: 32)
        statusItem = item
        item.button?.imageScaling = .scaleProportionallyDown
        item.button?.target = self
        item.button?.action = #selector(statusClicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        item.button?.setAccessibilityLabel("TriStatus")
        let content = PanelHostingController(rootView: PanelView(state: state))
        content.sizingOptions = [.preferredContentSize]
        let statusPanel = StatusPanel(content: content)
        panel = statusPanel
        content.panel = statusPanel
        statusPanel.onShow = { [weak self] in
            self?.state.panel(open: true); self?.recordInterface("panel.didShow")
        }
        statusPanel.onClose = { [weak self] in
            self?.state.panel(open: false); self?.recordInterface("panel.didClose")
        }
        state.interfaceSnapshot = { [weak self] in self?.interfaceObservation("snapshot") }
        state.onChange = { [weak self] in self?.render() }
        preferencesSubscription = state.preferences.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { [weak self] in self?.render(); self?.updateWindowTitles() }
        }
        screenObserver = NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
            object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor [weak self] in self?.render() }
            }
        appearanceObserver = item.button?.observe(\.effectiveAppearance, options: [.new]) { [weak self] _, _ in
            Task { @MainActor [weak self] in self?.render() }
        }
        render()
        state.start()
    }

    private func render() {
        guard let button = statusItem?.button else { return }
        let strings = self.strings
        let snapshot = StatusIconSnapshot(battery: state.battery, network: state.network, audio: state.audio, colorBluetooth: state.colorBluetooth)
        let size = StatusIcon.displaySize(availableHeight: button.bounds.height)
        let width = StatusIcon.itemWidth(displaySize: size)
        if statusItem?.length != width { statusItem?.length = width }
        let key = StatusIcon.key(snapshot: snapshot, appearance: button.effectiveAppearance, pointSize: size)
        if key != lastIconKey {
            button.image = StatusIcon.image(snapshot: snapshot, appearance: button.effectiveAppearance, pointSize: size)
            lastIconKey = key
            PanelUpdateEvidence.iconAssignment()
        }
        let summary = strings.format("Battery %@, %@, volume %@, %@", strings.text(state.battery.percentText),
            strings.text(state.network.label), strings.text(state.audio.volumeText), strings.text(state.audio.muteText))
        if summary != lastStatusSummary {
            button.toolTip = "TriStatus · " + summary
            button.setAccessibilityValue(summary)
            lastStatusSummary = summary
        }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        recordInterface("reopen.request")
        // Opening the app from Finder should reveal its status panel even without a Dock icon.
        route(.reopen, hasVisibleWindows: flag)
        return false
    }
    private func route(_ intent: PanelTransition.Intent, hasVisibleWindows: Bool = false) {
        for command in PanelTransition.commands(intent, shown: panel?.isShown ?? false,
            hasVisibleWindows: hasVisibleWindows, menuTracking: menuTracking, terminating: terminating) {
            switch command {
            case .show: showPanel()
            case .close: panel?.dismiss()
            case .menu: showMenu()
            case .settings: presentSettings()
            case .about: presentAbout()
            case .quit: NSApp.terminate(nil)
            }
        }
    }
    private func showPanel() {
        recordInterface("show.request")
        guard let panel, !panel.isShown, let button = statusItem?.button else { return }
        if let window = button.window, let screen = window.screen {
            let frame = window.convertToScreen(button.convert(button.bounds, to: nil))
            state.setAvailableHeight(min(frame.minY, screen.visibleFrame.maxY) - 8 - screen.visibleFrame.minY)
        }
        // Measure the same 340 pt content before computing its screen-point frame.
        if let content = panel.contentViewController as? PanelHostingController<PanelView> {
            let size = content.sizeThatFits(in: NSSize(width: PanelView.width, height: .greatestFiniteMagnitude))
            content.preferredContentSize = size
            panel.contentSize = size
        }
        NSApp.activate(ignoringOtherApps: true)
        panel.show(relativeTo: button.bounds, of: button)
        recordInterface("show.return")
    }
    @objc private func statusClicked() {
        recordInterface("status.action")
        route(NSApp.currentEvent?.type == .rightMouseUp ? .right : .left)
    }
    private func showMenu() {
        guard let button = statusItem?.button else { return }
        let menu = NSMenu()
        for (title, action) in [("Settings…", #selector(showSettings)), ("About TriStatus", #selector(showAbout)), ("Quit TriStatus", #selector(quit))] {
            let item = NSMenuItem(title: strings.text(title), action: action, keyEquivalent: "")
            item.target = self; menu.addItem(item)
        }
        menuTracking = true
        recordInterface("menu.begin")
        defer { menuTracking = false; recordInterface("menu.end") }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY), in: button)
    }
    @objc private func showSettings() { route(.settings) }
    private func presentSettings() {
        if settingsWindow == nil {
            let preferences = state.preferences
            let help = { [weak self] in self?.presentHelp() }
            settingsWindow = makeWindow(title: strings.text("TriStatus Settings"), view:
                AppLocalizedView(preferences: state.preferences) {
                    SettingsView(preferences: preferences, showHelp: { help() })
                })
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        recordInterface("settings.return")
    }
    @objc private func showAbout() { route(.about) }
    private func presentAbout() {
        if aboutWindow == nil {
            aboutWindow = makeWindow(title: strings.text("About TriStatus"), view:
                AppLocalizedView(preferences: state.preferences) { AboutView() })
        }
        NSApp.activate(ignoringOtherApps: true)
        aboutWindow?.makeKeyAndOrderFront(nil)
        recordInterface("about.return")
    }
    private func makeWindow<V: View>(title: String, view: V) -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = title
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        return window
    }
    private var strings: AppStrings { AppStrings(language: state.preferences.language) }
    private func updateWindowTitles() {
        settingsWindow?.title = strings.text("TriStatus Settings")
        aboutWindow?.title = strings.text("About TriStatus")
        helpWindow?.title = strings.text("TriStatus Help")
    }
    private func presentHelp() {
        panel?.dismiss()
        if helpWindow == nil {
            helpWindow = makeWindow(title: strings.text("TriStatus Help"), view:
                AppLocalizedView(preferences: state.preferences) { HelpView() })
        }
        NSApp.activate(ignoringOtherApps: true)
        helpWindow?.makeKeyAndOrderFront(nil)
    }
    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        // Tear down SwiftUI subscriptions when an auxiliary window closes.
        window.contentViewController = nil
        if window === settingsWindow { settingsWindow = nil }
        if window === aboutWindow { aboutWindow = nil }
        if window === helpWindow { helpWindow = nil }
    }
    @objc private func quit() { route(.quit) }
    func applicationWillTerminate(_ notification: Notification) {
        terminating = true
        recordInterface("app.terminate")
        state.stop()
        panel?.stop()
        preferencesSubscription = nil
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        screenObserver = nil
        appearanceObserver = nil
        settingsWindow?.close(); aboutWindow?.close(); helpWindow?.close()
        if let statusItem { NSStatusBar.system.removeStatusItem(statusItem) }
        statusItem = nil
        recordInterface("termination.complete")
    }
}

@MainActor
private final class PanelHostingController<Content: View>: NSHostingController<Content> {
    weak var panel: StatusPanel?
    // Standard responder-chain cancellation, with no key-event monitoring.
    override func cancelOperation(_ sender: Any?) { panel?.dismiss() }
}
