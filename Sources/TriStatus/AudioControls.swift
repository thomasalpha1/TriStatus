import Foundation
import CoreGraphics

enum UserAudioAction: Sendable, Equatable {
    case volume(device: UInt32, value: Float)
    case mute(device: UInt32, value: Bool)
    case output(device: UInt32)
    var isVolume: Bool { if case .volume = self { return true }; return false }
}

enum AudioControlFailure: Error, Sendable, Equatable {
    case unavailable, unsupported, targetChanged, invalidValue, cancelled, notVerified, balanceChanged
    case system(Int32)
    var message: String {
        switch self {
        case .unavailable: "Output is unavailable."
        case .unsupported: "This output does not support this control."
        case .targetChanged: "Output changed. Try again on the current output."
        case .invalidValue: "Invalid volume value."
        case .cancelled: "Operation expired or was cancelled. Current system state is shown."
        case .notVerified: "Change not confirmed. Current system state is shown."
        case .balanceChanged: "Stereo balance could not be confirmed. Current system state is shown."
        case let .system(status): "Audio operation failed (OSStatus \(status))."
        }
    }
}

final class AudioActionPermit: @unchecked Sendable {
    private let lock = NSLock()
    private var cancelled = false
    private let deadline: TimeInterval
    init(deadline: TimeInterval = ProcessInfo.processInfo.systemUptime + 4) { self.deadline = deadline }
    func cancel() { lock.lock(); cancelled = true; lock.unlock() }
    func isValid() -> Bool {
        lock.lock(); defer { lock.unlock() }
        return !cancelled && ProcessInfo.processInfo.systemUptime <= deadline
    }
}

protocol AudioControlIO {
    func read() -> AudioSnapshot
    func write(_ action: UserAudioAction, allowed: () -> Bool) throws(AudioControlFailure)
}

struct AudioActionResult: Sendable {
    var snapshot: AudioSnapshot
    let failure: AudioControlFailure?
    var verified: Bool { failure == nil }
}

enum AudioCommandExecutor {
    static func perform(_ action: UserAudioAction, io: any AudioControlIO, permit: AudioActionPermit) -> AudioActionResult {
        let before = io.read()
        guard permit.isValid() else { return AudioActionResult(snapshot: before, failure: .cancelled) }
        if let failure = validate(action, snapshot: before) { return AudioActionResult(snapshot: before, failure: failure) }
        let alreadySet: Bool
        if case let .volume(device, value) = action {
            alreadySet = before.defaultID == device && before.volume.map { abs($0 - value) < 0.000001 } == true
        } else { alreadySet = matches(action, snapshot: before) }
        if alreadySet { return AudioActionResult(snapshot: before, failure: nil) }
        var failure: AudioControlFailure?
        do { try io.write(action, allowed: permit.isValid) } catch { failure = error }
        let after = io.read() // Always read back, including setter errors. Never optimistically change the model.
        if !permit.isValid() { failure = .cancelled }
        if action.isVolume, before.volumeControl == .virtualMain, let balance = before.virtualBalance,
           after.virtualBalance.map({ abs($0 - balance) <= 0.01 }) != true, failure == nil {
            // Report actual state, never silently repair balance with another system write.
            failure = .balanceChanged
        }
        if failure == nil && !matches(action, snapshot: after) { failure = .notVerified }
        return AudioActionResult(snapshot: after, failure: failure)
    }

    private static func validate(_ action: UserAudioAction, snapshot: AudioSnapshot) -> AudioControlFailure? {
        switch action {
        case let .volume(device, value):
            guard AudioSnapshot.validVolume(value) != nil else { return .invalidValue }
            guard snapshot.defaultID == device else { return .targetChanged }
            guard snapshot.current?.alive == true else { return .unavailable }
            return snapshot.canSetVolume ? nil : .unsupported
        case let .mute(device, _):
            guard snapshot.defaultID == device else { return .targetChanged }
            guard snapshot.current?.alive == true else { return .unavailable }
            return snapshot.canSetMute ? nil : .unsupported
        case let .output(device):
            guard snapshot.availableOutputs.contains(where: { $0.id == device }) else { return .unavailable }
            return snapshot.outputSwitchWritable ? nil : .unsupported
        }
    }

    static func matches(_ action: UserAudioAction, snapshot: AudioSnapshot) -> Bool {
        switch action {
        case let .volume(device, value): snapshot.defaultID == device && snapshot.volume.map { abs($0 - value) <= 0.015 } == true
        case let .mute(device, value): snapshot.defaultID == device && snapshot.muted == value
        case let .output(device): snapshot.defaultID == device
        }
    }
}
