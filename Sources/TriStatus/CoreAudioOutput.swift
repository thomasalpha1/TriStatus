import Foundation
import CoreAudio

// Production backend. Tests deliberately do not compile/link this file.
struct CoreAudioOutput: AudioControlIO {
    func read() -> AudioSnapshot { AudioReader.read() }
    func write(_ action: UserAudioAction, allowed: () -> Bool) throws(AudioControlFailure) {
        switch action {
        case let .volume(device, value):
            let snapshot = AudioReader.read()
            guard snapshot.defaultID == device else { throw .targetChanged }
            guard snapshot.canSetVolume, let control = snapshot.volumeControl else { throw .unsupported }
            try checkDefault(device)
            try set(device, HAL.volumeAddress(control), value, allowed)
        case let .mute(device, value):
            try checkDefault(device)
            try set(device, HAL.address(kAudioDevicePropertyMute, kAudioDevicePropertyScopeOutput), UInt32(value ? 1 : 0), allowed)
        case let .output(device):
            guard AudioReader.read().availableOutputs.contains(where: { $0.id == device }) else { throw .unavailable }
            try set(UInt32(kAudioObjectSystemObject), HAL.address(kAudioHardwarePropertyDefaultOutputDevice), device, allowed)
        }
    }
    private func checkDefault(_ device: UInt32) throws(AudioControlFailure) {
        let (current, _) = HAL.scalar(UInt32(kAudioObjectSystemObject), HAL.address(kAudioHardwarePropertyDefaultOutputDevice), UInt32(0))
        let (alive, _) = HAL.scalar(device, HAL.address(kAudioDevicePropertyDeviceIsAlive), UInt32(0))
        guard current == device else { throw .targetChanged }
        guard alive == 1 else { throw .unavailable }
    }
    private func set<T>(_ device: UInt32, _ input: AudioObjectPropertyAddress, _ inputValue: T,
                        _ allowed: () -> Bool) throws(AudioControlFailure) {
        let (writable, status) = HAL.settable(device, input)
        guard status == noErr else { throw .system(status) }
        guard writable else { throw .unsupported }
        guard allowed() else { throw .cancelled }
        var address = input, value = inputValue
        let result = withUnsafePointer(to: &value) {
            AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<T>.size), $0)
        }
        guard result == noErr else { throw .system(result) }
    }
}
