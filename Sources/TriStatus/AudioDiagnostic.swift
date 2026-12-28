import Foundation

// Opt-in development evidence only. Never serialize audio device names or IDs.
struct AudioDiagnostic: Encodable {
    let outputCount: Int
    let listenerCount: Int
    let volume: Float?
    let muted: Bool?
    let bluetooth: Bool?
    let volumeWritable: Bool
    let muteWritable: Bool
    let outputSwitchWritable: Bool
    let statuses: [String: [Int32]]
    init(_ snapshot: AudioSnapshot) {
        outputCount = snapshot.availableOutputs.count; listenerCount = snapshot.listenerCount
        volume = snapshot.volume; muted = snapshot.muted; bluetooth = snapshot.isBluetooth
        volumeWritable = snapshot.volumeWritable; muteWritable = snapshot.muteWritable
        outputSwitchWritable = snapshot.outputSwitchWritable
        // Keep public API return codes, strip object IDs from diagnostic keys.
        var grouped: [String: [Int32]] = [:]
        for (key, value) in snapshot.statuses {
            let property = key.split(separator: ".").filter { UInt32($0) == nil }.joined(separator: ".")
            grouped[property, default: []].append(value)
        }
        statuses = grouped.mapValues { Array(Set($0)).sorted() }
    }
}
