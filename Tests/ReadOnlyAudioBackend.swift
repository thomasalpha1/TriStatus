// Only compiled into UI tests instead of the production writer. No HAL setter is linked.
struct CoreAudioOutput: AudioControlIO {
    func read() -> AudioSnapshot { AudioSnapshot(reason: "Read-only UI test backend") }
    func write(_ action: UserAudioAction, allowed: () -> Bool) throws(AudioControlFailure) { throw .unsupported }
}
