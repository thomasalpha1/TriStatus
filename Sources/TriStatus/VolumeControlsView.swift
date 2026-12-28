import SwiftUI

struct VolumeControlsView: View {
    @Environment(\.appStrings) private var strings
    @ObservedObject var state: SystemState
    let outputID: UInt32?
    @State private var draft: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(strings.text(state.audio.volumeText)).monospacedDigit()
                Spacer()
                Button(strings.text(state.audio.muted == true ? "Unmute" : "Mute")) { state.userToggleMute() }
                    .disabled(!state.audio.canSetMute || state.audioBusy || state.volumeGestureActive)
                    .help(strings.text(state.audio.canSetMute ? "Toggle mute on the current output" : "Mute control unavailable for this output"))
            }
            VolumeSlider(value: Binding(get: { draft ?? Double(state.audio.volume ?? 0) }, set: { value in
                draft = value
                // Capture this control's output, so a released gesture cannot retarget a new default.
                guard let device = outputID, state.audio.defaultID == device else { return }
                state.userSetVolume(Float(value), device: device)
            }), onEditingChanged: { active in
                state.setVolumeGestureActive(active)
                if !active && !state.audioBusy { draft = nil }
            }, label: strings.text("Output volume"))
            .disabled(!state.volumeControlEnabled)
            if !state.audio.canSetVolume { Text(strings.text("Volume control unavailable for this output.")).font(.caption).foregroundStyle(.secondary) }
            if !state.audio.canSetMute { Text(strings.text("Mute control unavailable for this output.")).font(.caption).foregroundStyle(.secondary) }
        }
        .onChange(of: state.volumeGestureActive) { _, active in if !active && !state.audioBusy { draft = nil } }
        .onChange(of: state.panelVisible) { _, visible in if !visible { draft = nil } }
        .onChange(of: state.audio.volume) { _, _ in if !state.volumeGestureActive && !state.audioBusy { draft = nil } }
        .onChange(of: state.audioBusy) { _, busy in if !busy && !state.volumeGestureActive { draft = nil } }
    }
}
