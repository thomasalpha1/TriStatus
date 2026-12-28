import Foundation
import IOKit.ps
import CoreAudio
import AudioToolbox

enum BatteryReader {
    static func read() -> BatterySnapshot {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef] else {
            return BatterySnapshot(reason: "Power source read failed")
        }
        for source in sources {
            guard let d = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any],
                  d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  d[kIOPSIsPresentKey] as? Bool != false else { continue }
            let percent = BatterySnapshot.percentage(current: (d[kIOPSCurrentCapacityKey] as? NSNumber)?.doubleValue,
                                                      maximum: (d[kIOPSMaxCapacityKey] as? NSNumber)?.doubleValue)
            return BatterySnapshot(percent: percent, charging: d[kIOPSIsChargingKey] as? Bool,
                                   externalPower: (d[kIOPSPowerSourceStateKey] as? String).map { $0 == kIOPSACPowerValue },
                                   reason: percent == nil ? "Capacity unavailable" : nil)
        }
        return BatterySnapshot(reason: "No internal battery reported")
    }
}

enum HAL {
    static func volumeAddress(_ control: AudioVolumeControl) -> AudioObjectPropertyAddress {
        address(control == .main ? kAudioDevicePropertyVolumeScalar : kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                kAudioDevicePropertyScopeOutput)
    }
    static func settable(_ id: UInt32, _ input: AudioObjectPropertyAddress) -> (Bool, OSStatus) {
        var a = input
        guard AudioObjectHasProperty(id, &a) else { return (false, kAudioHardwareUnknownPropertyError) }
        var writable: DarwinBoolean = false
        let status = AudioObjectIsPropertySettable(id, &a, &writable)
        return (status == noErr && writable.boolValue, status)
    }
    static func address(_ selector: UInt32, _ scope: UInt32 = kAudioObjectPropertyScopeGlobal,
                        _ element: UInt32 = kAudioObjectPropertyElementMain) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: element)
    }
    static func scalar<T>(_ id: UInt32, _ input: AudioObjectPropertyAddress, _ initial: T) -> (T?, OSStatus) {
        var a = input
        guard AudioObjectHasProperty(id, &a) else { return (nil, kAudioHardwareUnknownPropertyError) }
        var value = initial
        var size = UInt32(MemoryLayout<T>.size)
        let status = withUnsafeMutablePointer(to: &value) { AudioObjectGetPropertyData(id, &a, 0, nil, &size, $0) }
        guard status == noErr else { return (nil, status) }
        guard size == MemoryLayout<T>.size else { return (nil, kAudioHardwareBadPropertySizeError) }
        return (value, status)
    }
    static func ids(_ id: UInt32, _ input: AudioObjectPropertyAddress) -> ([UInt32]?, OSStatus) {
        var a = input, size: UInt32 = 0
        let query = AudioObjectGetPropertyDataSize(id, &a, 0, nil, &size)
        guard query == noErr else { return (nil, query) }
        guard size <= 1_048_576, size % 4 == 0 else { return (nil, kAudioHardwareBadPropertySizeError) }
        if size == 0 { return ([], noErr) }
        let capacity = size
        var values = [UInt32](repeating: 0, count: Int(size / 4))
        let status = values.withUnsafeMutableBytes { AudioObjectGetPropertyData(id, &a, 0, nil, &size, $0.baseAddress!) }
        guard status == noErr else { return (nil, status) }
        guard size <= capacity, size % 4 == 0 else { return (nil, kAudioHardwareBadPropertySizeError) }
        return (Array(values.prefix(Int(size / 4))), noErr)
    }
    static func name(_ id: UInt32) -> (String?, OSStatus) {
        var a = address(kAudioObjectPropertyName)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = AudioObjectGetPropertyData(id, &a, 0, nil, &size, &value)
        // Core Audio's CF property contract transfers ownership to the caller.
        let name = value?.takeRetainedValue() as String?
        return (status == noErr ? name : nil, status)
    }
    static func channelCount(_ id: UInt32) -> (Int?, OSStatus) {
        var a = address(kAudioDevicePropertyStreamConfiguration, kAudioDevicePropertyScopeOutput)
        var size: UInt32 = 0
        let query = AudioObjectGetPropertyDataSize(id, &a, 0, nil, &size)
        guard query == noErr else { return (nil, query) }
        guard size >= MemoryLayout<AudioBufferList>.size, size <= 1_048_576 else { return (nil, kAudioHardwareBadPropertySizeError) }
        let capacity = size
        let raw = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { raw.deallocate() }
        let status = AudioObjectGetPropertyData(id, &a, 0, nil, &size, raw)
        guard status == noErr else { return (nil, status) }
        guard size <= capacity, size >= MemoryLayout<AudioBufferList>.size else { return (nil, kAudioHardwareBadPropertySizeError) }
        let list = raw.assumingMemoryBound(to: AudioBufferList.self)
        let offset = MemoryLayout<AudioBufferList>.offset(of: \AudioBufferList.mBuffers)!
        guard offset + Int(list.pointee.mNumberBuffers) * MemoryLayout<AudioBuffer>.size <= Int(size) else {
            return (nil, kAudioHardwareBadPropertySizeError)
        }
        return (UnsafeMutableAudioBufferListPointer(list).reduce(0) { $0 + Int($1.mNumberChannels) }, noErr)
    }
}

enum AudioReader {
    static func read() -> AudioSnapshot {
        let system = UInt32(kAudioObjectSystemObject)
        var result = AudioSnapshot()
        let (id, ds) = HAL.scalar(system, HAL.address(kAudioHardwarePropertyDefaultOutputDevice), UInt32(0))
        result.statuses["defaultOutput"] = ds
        let (switchWritable, switchStatus) = HAL.settable(system, HAL.address(kAudioHardwarePropertyDefaultOutputDevice))
        result.outputSwitchWritable = switchWritable
        result.statuses["defaultOutput.settable"] = switchStatus
        result.defaultID = id == kAudioObjectUnknown ? nil : id
        let (ids, ls) = HAL.ids(system, HAL.address(kAudioHardwarePropertyDevices))
        result.statuses["deviceList"] = ls
        for deviceID in ids ?? [] {
            let (streams, ss) = HAL.ids(deviceID, HAL.address(kAudioDevicePropertyStreams, kAudioDevicePropertyScopeOutput))
            result.statuses["\(deviceID).outputStreams"] = ss
            guard let streams, !streams.isEmpty else { continue }
            let (name, ns) = HAL.name(deviceID)
            let (transport, ts) = HAL.scalar(deviceID, HAL.address(kAudioDevicePropertyTransportType), UInt32(0))
            let (alive, als) = HAL.scalar(deviceID, HAL.address(kAudioDevicePropertyDeviceIsAlive), UInt32(0))
            let (eligible, es) = HAL.scalar(deviceID, HAL.address(kAudioDevicePropertyDeviceCanBeDefaultDevice, kAudioDevicePropertyScopeOutput), UInt32(0))
            result.statuses["\(deviceID).name"] = ns
            result.statuses["\(deviceID).transport"] = ts
            result.statuses["\(deviceID).alive"] = als
            result.statuses["\(deviceID).eligible"] = es
            result.devices.append(AudioDeviceSnapshot(id: deviceID, name: name, transport: transport,
                                                      alive: alive.map { $0 != 0 }, eligible: eligible.map { $0 != 0 }))
        }
        guard let id = result.defaultID, result.current != nil else {
            result.reason = "No default output visible (HAL \(ds), list \(ls))"
            return result
        }
        let (count, cs) = HAL.channelCount(id)
        result.statuses["outputChannels"] = cs
        for element in 0...UInt32(min(count ?? 0, 32)) {
            let (volume, vs) = HAL.scalar(id, HAL.address(kAudioDevicePropertyVolumeScalar, kAudioDevicePropertyScopeOutput, element), Float(0))
            let (mute, ms) = HAL.scalar(id, HAL.address(kAudioDevicePropertyMute, kAudioDevicePropertyScopeOutput, element), UInt32(0))
            result.statuses["volume.\(element)"] = vs
            result.statuses["mute.\(element)"] = ms
            // Capability checks are reads, including devices with channel-only hardware controls.
            let (channelWritable, channelStatus) = HAL.settable(id, HAL.address(kAudioDevicePropertyVolumeScalar, kAudioDevicePropertyScopeOutput, element))
            result.statuses["volume.\(element).settable"] = channelStatus
            result.statuses["volume.\(element).writable"] = channelWritable ? 1 : 0
            result.channels.append(AudioChannel(element: element, volume: AudioSnapshot.validVolume(volume), muted: mute.map { $0 != 0 }))
        }
        result.muted = result.channels.first?.muted
        let (vw, vs) = HAL.settable(id, HAL.address(kAudioDevicePropertyVolumeScalar, kAudioDevicePropertyScopeOutput))
        let (mw, ms) = HAL.settable(id, HAL.address(kAudioDevicePropertyMute, kAudioDevicePropertyScopeOutput))
        // The public virtual main property preserves relative channel balance; never average
        // channel readings or issue a sequence of independent channel writes.
        let virtualAddress = HAL.volumeAddress(.virtualMain)
        let (virtual, virtualStatus) = HAL.scalar(id, virtualAddress, Float(0))
        let (virtualWritable, virtualSetStatus) = HAL.settable(id, virtualAddress)
        let reading = AudioVolumeReading.select(main: result.channels.first?.volume, mainWritable: vw,
                                               virtual: virtual, virtualWritable: virtualWritable)
        result.volume = reading?.value
        result.volumeControl = reading?.control
        result.volumeWritable = reading?.writable == true
        result.statuses["virtualMainVolume.read"] = virtualStatus
        result.statuses["virtualMainVolume.settable"] = virtualSetStatus
        result.statuses["virtualMainVolume.writable"] = virtualWritable ? 1 : 0
        let (balance, balanceStatus) = HAL.scalar(id, HAL.address(kAudioHardwareServiceDeviceProperty_VirtualMainBalance, kAudioDevicePropertyScopeOutput), Float(0))
        result.virtualBalance = AudioSnapshot.validVolume(balance)
        result.statuses["virtualBalance.read"] = balanceStatus
        result.muteWritable = mw && result.muted != nil
        result.statuses["mainVolume.settable"] = vs
        result.statuses["mainMute.settable"] = ms
        result.reason = result.volume == nil ? "Main and virtual main volume unavailable" : nil
        return result
    }
}

// All mutable state belongs to queue. The UI never registers listeners.
final class AudioMonitor: @unchecked Sendable {
    let queue = DispatchQueue(label: "TriStatus.audio", qos: .utility)
    private var registrations: [(UInt32, AudioObjectPropertyAddress)] = []
    private var block: AudioObjectPropertyListenerBlock?
    private var stopped = false

    func performUserAction(_ action: UserAudioAction, permit: AudioActionPermit,
                           completion: @escaping @Sendable (AudioActionResult) -> Void) {
        queue.async { [self] in
            guard !stopped else { return }
            var result = AudioCommandExecutor.perform(action, io: CoreAudioOutput(), permit: permit)
            result.snapshot.listenerCount = registrations.count
            completion(result)
        }
    }

    func read(changed: @escaping @Sendable () -> Void, completion: @escaping @Sendable (AudioSnapshot) -> Void) {
        queue.async { [self] in
            guard !stopped else { return }
            var result = AudioReader.read()
            let device = result.defaultID
            var desired = [(UInt32(kAudioObjectSystemObject), HAL.address(kAudioHardwarePropertyDevices)),
                           (UInt32(kAudioObjectSystemObject), HAL.address(kAudioHardwarePropertyDefaultOutputDevice))]
            if let device {
                // Use the same selected property for read, write and notifications. Existing
                // channel listeners also catch drivers that only notify their physical controls.
                if result.volumeControl == .virtualMain { desired.append((device, HAL.volumeAddress(.virtualMain))) }
                desired.append((device, HAL.address(kAudioDevicePropertyDeviceIsAlive)))
                desired.append((device, HAL.address(kAudioDevicePropertyTransportType)))
                for channel in result.channels {
                    desired.append((device, HAL.address(kAudioDevicePropertyVolumeScalar, kAudioDevicePropertyScopeOutput, channel.element)))
                    desired.append((device, HAL.address(kAudioDevicePropertyMute, kAudioDevicePropertyScopeOutput, channel.element)))
                }
            }
            if block == nil { block = { _, _ in changed() } }
            let equal: ((UInt32, AudioObjectPropertyAddress), (UInt32, AudioObjectPropertyAddress)) -> Bool = {
                $0.0 == $1.0 && $0.1.mSelector == $1.1.mSelector && $0.1.mScope == $1.1.mScope && $0.1.mElement == $1.1.mElement
            }
            // Retain failed removals for retry rather than forgetting a live registration.
            for old in registrations where !desired.contains(where: { equal($0, old) }) {
                var a = old.1
                let status = AudioObjectRemovePropertyListenerBlock(old.0, &a, queue, block!)
                result.statuses["removeListener.\(old.0).\(a.mSelector).\(a.mElement)"] = status
                if status == noErr || status == kAudioHardwareBadObjectError { registrations.removeAll { equal($0, old) } }
            }
            for item in desired where !registrations.contains(where: { equal($0, item) }) {
                var a = item.1
                guard AudioObjectHasProperty(item.0, &a) else { continue }
                let status = AudioObjectAddPropertyListenerBlock(item.0, &a, queue, block!)
                result.statuses["addListener.\(item.0).\(a.mSelector).\(a.mElement)"] = status
                if status == noErr { registrations.append(item) }
            }
            result.listenerCount = registrations.count
            completion(result)
        }
    }
    func stop() {
        queue.async { [self] in
            stopped = true
            if let block {
                for item in registrations {
                    var a = item.1
                    _ = AudioObjectRemovePropertyListenerBlock(item.0, &a, queue, block)
                }
            }
            registrations.removeAll()
            block = nil
        }
    }
}
