import Foundation

final class MemoryAudio: AudioControlIO {
    var snapshot = AudioSnapshot()
    var writes: [UserAudioAction] = []
    var failure: AudioControlFailure?
    var ignoreWrite = false
    var balanceAfterWrite: Float?
    var snapshotAfterWrite: AudioSnapshot?
    var failureAfterWrite: AudioControlFailure?
    var readCount = 0
    func read() -> AudioSnapshot { readCount += 1; return snapshot }
    func write(_ action: UserAudioAction, allowed: () -> Bool) throws(AudioControlFailure) {
        guard allowed() else { throw .cancelled }
        if let failure { throw failure }
        writes.append(action)
        if !ignoreWrite {
            switch action {
            case let .volume(_, value):
                snapshot.volume = value
                if let balanceAfterWrite { snapshot.virtualBalance = balanceAfterWrite }
            case let .mute(_, value): snapshot.muted = value
            case let .output(device): snapshot.defaultID = device
            }
        }
        if let snapshotAfterWrite { snapshot = snapshotAfterWrite }
        if let failureAfterWrite { throw failureAfterWrite }
    }
}

@main
struct AudioControlTests {
    static func main() {
        let main = AudioVolumeReading.select(main: 0.4, mainWritable: true, virtual: 0.6, virtualWritable: true)
        assert(main?.control == .main && main?.value == 0.4)
        let airpods = AudioVolumeReading.select(main: nil, mainWritable: false, virtual: 0.33, virtualWritable: true)
        assert(airpods?.control == .virtualMain && airpods?.value == 0.33 && airpods?.writable == true)
        assert(AudioVolumeReading.select(main: .nan, mainWritable: true, virtual: 0.2, virtualWritable: true)?.control == .virtualMain)
        assert(AudioVolumeReading.select(main: 0.5, mainWritable: false, virtual: 0.2, virtualWritable: true)?.control == .virtualMain)
        assert(AudioVolumeReading.select(main: nil, mainWritable: false, virtual: nil, virtualWritable: true) == nil)
        assert(AudioVolumeReading.select(main: nil, mainWritable: false, virtual: 0.2, virtualWritable: false)?.writable == false)
        assert(AudioVolumeReading.select(main: 0.4, mainWritable: false, virtual: nil, virtualWritable: false)?.writable == false)
        assert(AudioVolumeReading.select(main: nil, mainWritable: true, virtual: 1.5, virtualWritable: true) == nil)
        // Re-evaluate on every snapshot, rather than retaining an AirPods capability for speakers.
        assert(AudioVolumeReading.select(main: 0.25, mainWritable: true, virtual: nil, virtualWritable: false)?.control == .main)
        let io = MemoryAudio()
        io.snapshot.defaultID = 2
        io.snapshot.devices = [AudioDeviceSnapshot(id: 1, name: "Other", transport: 0, alive: true, eligible: true),
                               AudioDeviceSnapshot(id: 2, name: "Current", transport: 0x626c746e, alive: true, eligible: true)]
        io.snapshot.volume = 0.25; io.snapshot.muted = false
        io.snapshot.volumeWritable = true; io.snapshot.muteWritable = true; io.snapshot.outputSwitchWritable = true
        assert(io.snapshot.availableOutputs.map(\.id) == [2, 1])
        func perform(_ action: UserAudioAction, permit: AudioActionPermit = AudioActionPermit()) -> AudioActionResult {
            AudioCommandExecutor.perform(action, io: io, permit: permit)
        }
        assert(perform(.volume(device: 2, value: 0.5)).verified)
        assert(io.snapshot.volume == 0.5 && io.snapshot.muted == false)
        io.snapshot.volumeControl = .virtualMain
        io.snapshot.virtualBalance = 0.3
        assert(perform(.volume(device: 2, value: 0.6)).verified)
        assert(io.snapshot.virtualBalance == 0.3)
        io.balanceAfterWrite = 0.5
        assert(perform(.volume(device: 2, value: 0.7)).failure == .balanceChanged,
               "A virtual volume write must not claim success if actual stereo balance changed")
        assert(io.snapshot.volume == 0.7 && io.snapshot.virtualBalance == 0.5)
        io.balanceAfterWrite = nil
        io.snapshot.volumeControl = .main
        let smallChangeCount = io.writes.count
        assert(perform(.volume(device: 2, value: 0.505)).verified)
        assert(io.writes.count == smallChangeCount + 1, "A small explicit slider change must not be skipped by verification tolerance")
        assert(perform(.mute(device: 2, value: true)).verified)
        assert(perform(.mute(device: 2, value: false)).verified)
        assert(perform(.volume(device: 1, value: 0.6)).failure == .targetChanged)
        assert(perform(.volume(device: 2, value: .nan)).failure == .invalidValue)
        assert(perform(.volume(device: 2, value: 2)).failure == .invalidValue)
        let before = io.writes.count
        io.snapshot.volumeWritable = false
        assert(perform(.volume(device: 2, value: 0.7)).failure == .unsupported)
        assert(io.writes.count == before)
        io.snapshot.volumeWritable = true
        let cancelled = AudioActionPermit(); cancelled.cancel()
        assert(perform(.volume(device: 2, value: 0.7), permit: cancelled).failure == .cancelled)
        assert(perform(.volume(device: 2, value: 0.7), permit: AudioActionPermit(deadline: 0)).failure == .cancelled)
        assert(io.writes.count == before)
        io.failure = .system(-123)
        assert(perform(.volume(device: 2, value: 0.7)).failure == .system(-123))
        io.failure = nil; io.ignoreWrite = true
        assert(perform(.volume(device: 2, value: 0.7)).failure == .notVerified)
        io.ignoreWrite = false
        assert(perform(.output(device: 999)).failure == .unavailable)
        assert(perform(.output(device: 1)).verified)
        assert(io.snapshot.availableOutputs.first?.id == 1)
        let sameCount = io.writes.count
        assert(perform(.output(device: 1)).verified && io.writes.count == sameCount)
        io.snapshot.muteWritable = false
        assert(perform(.mute(device: 1, value: true)).failure == .unsupported)
        io.snapshot.outputSwitchWritable = false
        assert(perform(.output(device: 2)).failure == .unsupported)
        io.snapshot.devices[0] = AudioDeviceSnapshot(id: 1, name: "Gone", transport: 0, alive: false, eligible: true)
        assert(perform(.volume(device: 1, value: 0.6)).failure == .unavailable)
        assert(io.writes.count == sameCount)
        testVirtualReadbackFailures()
        print("PASS: memory-only audio writes, capabilities, races, cancellation, errors, readback, sorting (wheel audio feature removed)")
    }

    static func testVirtualReadbackFailures() {
        var before = AudioSnapshot()
        before.defaultID = 1
        before.devices = [AudioDeviceSnapshot(id: 1, name: "Stereo", transport: 0, alive: true, eligible: true)]
        before.volume = 0.4; before.volumeControl = .virtualMain; before.volumeWritable = true
        before.virtualBalance = 0.25
        before.channels = [AudioChannel(element: 1, volume: 0.2, muted: nil),
                           AudioChannel(element: 2, volume: 0.4, muted: nil)]
        let action = UserAudioAction.volume(device: 1, value: 0.6)
        func run(after: AudioSnapshot, error: AudioControlFailure? = nil) -> AudioActionResult {
            let backend = MemoryAudio(); backend.snapshot = before
            backend.snapshotAfterWrite = after; backend.failureAfterWrite = error
            let result = AudioCommandExecutor.perform(action, io: backend, permit: AudioActionPermit())
            assert(backend.writes.count == 1, "No repair, rollback or retry after a partial driver effect")
            assert(backend.readCount == 2, "Read actual state even when a setter returns an error")
            assert(result.snapshot.channels.map(\.volume) == after.channels.map(\.volume))
            assert(result.snapshot.volume == after.volume)
            assert(result.snapshot.virtualBalance == after.virtualBalance)
            return result
        }
        var after = before
        after.volume = 0.6
        after.channels = [AudioChannel(element: 1, volume: 0.3, muted: nil),
                          AudioChannel(element: 2, volume: 0.6, muted: nil)]
        assert(run(after: after).verified) // Preserve a non-centered balance in the memory model.
        after.virtualBalance = nil
        assert(run(after: after).failure == .balanceChanged, "Lost balance readback cannot confirm preservation")
        after.virtualBalance = 0.5
        after.channels[0] = AudioChannel(element: 1, volume: 0.2, muted: nil)
        assert(run(after: after).failure == .balanceChanged)
        after.volume = 0.45
        assert(run(after: after).failure == .balanceChanged, "Volume settling must not erase a balance failure")
        assert(run(after: after, error: .system(-123)).failure == .system(-123),
               "Retain a setter error even if some hardware state changed")
        after.virtualBalance = 0.25; after.volume = 0.45
        assert(run(after: after).failure == .notVerified)
        print("PASS: virtual balance loss/change, partial effects, setter errors, actual readback and no repair writes")
    }
}
