import SwiftUI

struct PanelView: View {
    static let width: CGFloat = 340
    let state: SystemState
    @ObservedObject private var preferences: AppPreferences
    @ObservedObject private var overview: PanelOverviewState
    init(state: SystemState) { self.state = state; self.overview = state.overview; self.preferences = state.preferences }

    var body: some View {
        let _ = PanelUpdateEvidence.section("Panel")
        VStack(alignment: .leading, spacing: 12) {
            Text("TriStatus").font(.headline)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    BatteryModule(state: state, battery: overview.battery).equatable()
                    Divider().padding(.vertical, 12)
                    NetworkModule(state: state, network: overview.network).equatable()
                    Divider().padding(.vertical, 12)
                    VolumeModule(state: state)
                    if let message = overview.settingsMessage { Text(AppStrings(language: preferences.language).text(message)).font(.caption).foregroundStyle(.secondary).padding(.top, 8) }
                }.frame(width: Self.width - 52, alignment: .leading).padding(.trailing, 16)
            }.scrollBounceBehavior(.basedOnSize)
        }.padding(18).frame(width: Self.width, height: overview.height, alignment: .topLeading)
        .environment(\.appStrings, AppStrings(language: preferences.language))
    }
}

private struct VolumeModule: View {
    @ObservedObject var state: SystemState
    @Environment(\.appStrings) private var strings
    var body: some View {
        panelSection("Volume", symbol: "speaker.wave.2", state: state, strings: strings, settings: .sound) {
            VolumeControlsView(state: state, outputID: state.audio.defaultID).id(state.audio.defaultID)
            Text(strings.text("Output")).font(.caption).foregroundStyle(.secondary).padding(.top, 5)
            if state.audio.availableOutputs.isEmpty { Text(state.audio.current?.name ?? strings.text("Audio output unavailable")).font(.caption).foregroundStyle(.secondary) }
            ForEach(state.audio.availableOutputs) { device in
                if device.id == state.audio.defaultID {
                    outputRow(device).accessibilityElement(children: .combine)
                        .accessibilityLabel(strings.format("%@, current output", device.name ?? strings.text("Audio output")))
                } else {
                    Button { state.userSelectOutput(device.id) } label: { outputRow(device) }
                        .buttonStyle(.plain).disabled(state.audioBusy || state.volumeGestureActive || !state.audio.outputSwitchWritable)
                }
            }
            if !state.audio.outputSwitchWritable { Text(strings.text("Output switching unavailable.")).font(.caption).foregroundStyle(.secondary) }
            if let message = state.audioActionMessage { Text(strings.text(message)).font(.caption).foregroundStyle(.secondary) }
        }
    }
    private func outputRow(_ device: AudioDeviceSnapshot) -> some View {
        HStack(alignment: .top) {
            Image(systemName: device.id == state.audio.defaultID ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(device.id == state.audio.defaultID ? Color.accentColor : Color.secondary)
            Text(device.name ?? strings.text("Unavailable")).lineLimit(2)
            Spacer(minLength: 0)
        }.font(.callout).contentShape(Rectangle())
    }
}

// Equatable module boundaries ignore audio-only publications, while keeping actual
// battery/path changes and the Network module's own SSID observation live.
private struct BatteryModule: View, Equatable {
    @Environment(\.appStrings) private var strings
    let state: SystemState
    let battery: BatterySnapshot
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool { lhs.state === rhs.state && lhs.battery == rhs.battery }
    var body: some View {
        panelSection("Battery", symbol: "battery.75percent", state: state, strings: strings, settings: .battery) {
            HStack(alignment: .center) {
                Text(strings.text(battery.percentText)).font(.title2.weight(.semibold)).monospacedDigit()
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    if let power = battery.externalPower { Text(strings.text(power ? "External power" : "Battery power")) }
                    if let charging = battery.charging { Text(strings.text(charging ? "Charging" : "Not charging")) }
                }.font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
private struct NetworkModule: View, Equatable {
    let state: SystemState
    let network: NetworkSnapshot
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool { lhs.state === rhs.state && lhs.network == rhs.network }
    var body: some View { NetworkModuleContent(state: state, network: network, wifiName: state.wifiName) }
}
private struct NetworkModuleContent: View {
    @Environment(\.appStrings) private var strings
    let state: SystemState
    let network: NetworkSnapshot
    @ObservedObject var wifiName: WiFiNameState
    var body: some View {
        panelSection("Network", symbol: network.symbol, state: state, strings: strings, settings: .wifi) {
            panelRow(strings.text("Connection"), strings.text(network.label))
            if network.kind == .wifi { wifiNameRow }
        }
    }
    @ViewBuilder private var wifiNameRow: some View {
        if wifiName.permission.canRead {
            HStack(alignment: .firstTextBaseline) {
                Text(wifiName.ssid ?? (strings.text(wifiName.loading ? "Reading Wi-Fi name…" : "Wi-Fi name unavailable")))
                    .font(.callout).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Button { wifiName.refresh() } label: { Image(systemName: "arrow.clockwise") }
                    .accessibilityLabel(strings.text("Refresh Wi-Fi name")).disabled(wifiName.loading)
            }
        } else if wifiName.permission == .notDetermined {
            Button(strings.text(wifiName.requestPending ? "Waiting for permission…" : "Show Wi-Fi Name…")) { wifiName.requestSSIDAccess() }
                .disabled(wifiName.requestPending).font(.caption).help(strings.text("macOS requires Location access to show the Wi-Fi name. No location coordinates are collected."))
        } else {
            HStack {
                Text(strings.text("Wi-Fi name needs Location access.")).font(.caption).foregroundStyle(.secondary)
                Spacer(minLength: 4)
                Button { state.openSystemSettings(.location) } label: { Image(systemName: "location") }
                    .accessibilityLabel(strings.text("Location Settings"))
            }
        }
    }
}

@MainActor private func panelSection<Content: View>(_ title: String, symbol: String, state: SystemState, strings: AppStrings,
                                                   settings: SystemSettingsTarget,
                                                   @ViewBuilder content: () -> Content) -> some View {
    let _ = PanelUpdateEvidence.section(title)
    return VStack(alignment: .leading, spacing: 7) {
        HStack {
            Label(strings.text(title), systemImage: symbol).font(.subheadline.weight(.semibold))
            Spacer()
            Button { state.openSystemSettings(settings) } label: {
                Text(strings.text("Settings"))
                    .frame(minWidth: 44, minHeight: 22)
                    .contentShape(Rectangle())
            }
            .font(.caption).controlSize(.small)
            .buttonStyle(SettingsButtonStyle()).foregroundStyle(.secondary)
            .help(strings.text(settings == .battery ? "Battery Settings" : settings == .wifi ? "Wi-Fi Settings" : "Sound Settings"))
            .accessibilityLabel(strings.text(settings == .battery ? "Battery Settings" : settings == .wifi ? "Wi-Fi Settings" : "Sound Settings"))
        }.padding(.bottom, 2)
        content()
    }
}
@MainActor private func panelRow(_ title: String, _ value: String) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 14) {
        Text(title).foregroundStyle(.secondary)
        Spacer(minLength: 4)
        Text(value).multilineTextAlignment(.trailing).textSelection(.enabled)
    }.font(.callout)
}


// Only the three module settings buttons use this style. Background drawing
// does not change the existing label frame, typography or native Button action.
private struct SettingsButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SettingsButtonSurface(label: configuration.label, pressed: configuration.isPressed)
    }
}
private struct SettingsButtonSurface<Label: View>: View {
    let label: Label
    let pressed: Bool
    @Environment(\.isEnabled) private var enabled
    @State private var hovered = false
    var body: some View {
        label
            .background {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Color.primary.opacity(enabled ? (pressed ? 0.16 : hovered ? 0.10 : 0.06) : 0.03))
            }
            .onHover { hovered = $0 }
    }
}
