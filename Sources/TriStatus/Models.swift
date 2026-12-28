import Foundation

struct BatterySnapshot: Codable, Sendable, Equatable {
    var percent: Double?
    var charging: Bool?
    var externalPower: Bool?
    var reason: String? = "Unavailable"

    static func percentage(current: Double?, maximum: Double?) -> Double? {
        guard let current, let maximum, current.isFinite, maximum.isFinite,
              current >= 0, maximum > 0 else { return nil }
        return min(100, current / maximum * 100)
    }
    var percentText: String { percent.map { "\(Int($0.rounded()))%" } ?? "Unavailable" }
}

struct NetworkSnapshot: Codable, Sendable, Equatable {
    enum Kind: String, Codable { case wifi, ethernet, offline, other, unavailable }
    var kind: Kind = .unavailable
    static func classify(available: Bool, wifi: Bool, ethernet: Bool) -> Kind {
        guard available else { return .offline }
        if wifi && !ethernet { return .wifi }
        if ethernet && !wifi { return .ethernet }
        return .other
    }
    var label: String {
        switch kind {
        case .wifi: "Wi-Fi"
        case .ethernet: "Ethernet"
        case .offline: "Offline"
        case .other: "Network available"
        case .unavailable: "Unavailable"
        }
    }
    var symbol: String {
        switch kind {
        case .wifi: "wifi"
        case .ethernet: "network"
        case .offline: "wifi.slash"
        case .other: "network"
        case .unavailable: "questionmark"
        }
    }
}

struct AudioChannel: Codable, Sendable {
    let element: UInt32
    let volume: Float?
    let muted: Bool?
}
struct AudioDeviceSnapshot: Codable, Sendable, Identifiable {
    let id: UInt32
    let name: String?
    let transport: UInt32?
    let alive: Bool?
    let eligible: Bool?
}
enum AudioVolumeControl: String, Codable, Sendable { case main, virtualMain }

struct AudioVolumeReading: Sendable {
    let control: AudioVolumeControl
    let value: Float
    let writable: Bool
    static func select(main: Float?, mainWritable: Bool, virtual: Float?, virtualWritable: Bool) -> Self? {
        let candidates: [Self] = [AudioSnapshot.validVolume(main).map { Self(control: .main, value: $0, writable: mainWritable) },
                                 AudioSnapshot.validVolume(virtual).map { Self(control: .virtualMain, value: $0, writable: virtualWritable) }].compactMap { $0 }
        return candidates.first { $0.writable } ?? candidates.first
    }
}
struct AudioSnapshot: Codable, Sendable {
    var defaultID: UInt32?
    var devices: [AudioDeviceSnapshot] = []
    var volume: Float?
    var volumeControl: AudioVolumeControl?
    var virtualBalance: Float?
    var muted: Bool?
    var channels: [AudioChannel] = []
    var statuses: [String: Int32] = [:]
    var reason: String? = "Unavailable"
    var listenerCount: Int = 0
    var volumeWritable = false
    var muteWritable = false
    var outputSwitchWritable = false
    var current: AudioDeviceSnapshot? { devices.first { $0.id == defaultID } }
    var availableOutputs: [AudioDeviceSnapshot] {
        devices.filter { $0.alive == true && $0.eligible == true }.sorted {
            if ($0.id == defaultID) != ($1.id == defaultID) { return $0.id == defaultID }
            let comparison = ($0.name ?? "").localizedStandardCompare($1.name ?? "")
            return comparison == .orderedSame ? $0.id < $1.id : comparison == .orderedAscending
        }
    }
    var canSetVolume: Bool { current?.alive == true && volumeWritable && Self.validVolume(volume) != nil }
    var canSetMute: Bool { current?.alive == true && muteWritable && muted != nil }
    var isBluetooth: Bool? { Self.bluetooth(transport: current?.transport) }
    static func validVolume(_ value: Float?) -> Float? {
        guard let value, value.isFinite, (0...1).contains(value) else { return nil }
        return value
    }
    static func dotCount(volume: Float?, muted: Bool?) -> Int? {
        if muted == true { return 0 }
        guard let volume = validVolume(volume) else { return nil }
        return Int(ceil(volume * 4))
    }
    static func bluetooth(transport: UInt32?) -> Bool? {
        guard let transport, transport != 0, transport != 0x67727570, transport != 0x76697274 else { return nil }
        return transport == 0x626c7565 || transport == 0x626c6561
    }
    var volumeText: String { volume.map { "\(Int(($0 * 100).rounded()))%" } ?? "Unavailable" }
    var muteText: String { muted.map { $0 ? "Muted" : "Not muted" } ?? "Unavailable" }
}
