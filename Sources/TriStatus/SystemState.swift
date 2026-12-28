import AppKit
import Combine
import Network
import IOKit.ps

@MainActor
final class SystemState: ObservableObject {
    let overview = PanelOverviewState()
    let wifiName: WiFiNameState
    let preferences: AppPreferences
    init(wifiName: WiFiNameState = WiFiNameState(), preferences: AppPreferences = AppPreferences()) {
        self.wifiName = wifiName; self.preferences = preferences
    }
    @Published private(set) var settingsMessage: String? { didSet { overview.update(settingsMessage: settingsMessage) } }
    @Published private(set) var panelHeight: CGFloat = 380 { didSet { overview.update(height: panelHeight) } }
    @Published var battery = BatterySnapshot() { didSet { overview.update(battery: battery) } }
    @Published var network = NetworkSnapshot() { didSet { overview.update(network: network) } }
    @Published var audio = AudioSnapshot()
    @Published private(set) var audioBusy = false
    @Published private(set) var volumeGestureActive = false
    @Published private(set) var audioActionMessage: String?
    @Published private(set) var panelVisible = false
    private var audioEpoch: UInt64 = 0
    private var activeAudioToken: UUID?
    private var activeAudioAction: UserAudioAction?
    private var activeAudioPermit: AudioActionPermit?
    private var pendingVolume: UserAudioAction?
    private var awaitingAudioVerification: UserAudioAction?
    private(set) var userAudioActionCount = 0
    var colorBluetooth: Bool {
        get { preferences.colorBluetooth }
        set { preferences.colorBluetooth = newValue }
    }
    var onChange: (() -> Void)?
    private let batteryQueue = DispatchQueue(label: "TriStatus.battery", qos: .utility)
    private let audioMonitor = AudioMonitor()
    private var pathMonitor: NWPathMonitor?
    private var batterySource: CFRunLoopSource?
    private var wakeObserver: NSObjectProtocol?
    private var refreshTimer: Timer?
    private var batteryFlight: UUID?
    private var audioFlight: UUID?
    private var expired = Set<UUID>()
    private var audioPending = false
    private var running = false
    private(set) var panelOpenCount = 0
    private(set) var panelCloseCount = 0
    var popoverEvidence = PopoverEvidence()
    var interfaceSnapshot: (() -> PopoverObservation?)?

    func start() {
        guard !running else { return }
        running = true
        wifiName.onChange = { [weak self] in self?.writeDiagnostics() }
        batterySource = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            MainActor.assumeIsolated {
                Unmanaged<SystemState>.fromOpaque(context).takeUnretainedValue().refreshBattery()
            }
        }, Unmanaged.passUnretained(self).toOpaque())?.takeRetainedValue()
        if let batterySource { CFRunLoopAddSource(CFRunLoopGetMain(), batterySource, .commonModes) }
        let monitor = NWPathMonitor()
        pathMonitor = monitor
        monitor.pathUpdateHandler = { [weak self] path in
            let kind: NetworkSnapshot.Kind = path.status == .requiresConnection ? .unavailable :
                NetworkSnapshot.classify(available: path.status == .satisfied,
                                         wifi: path.usesInterfaceType(.wifi), ethernet: path.usesInterfaceType(.wiredEthernet))
            let snapshot = NetworkSnapshot(kind: kind)
            Task { @MainActor [weak self] in
                guard let self, self.running else { return }
                self.network = snapshot
                self.wifiName.setContext(visible: self.panelVisible, isWiFi: snapshot.kind == .wifi)
                self.updated()
            }
        }
        monitor.start(queue: DispatchQueue(label: "TriStatus.path", qos: .utility))
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor [weak self] in self?.refreshBattery(); self?.refreshAudio() }
        }
        // Bounded low-frequency recovery in case a driver misses a notification.
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.refreshBattery(); self?.refreshAudio() }
        }
        refreshBattery()
        refreshAudio()
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            guard let self, self.running, self.network.kind == .unavailable else { return }
            self.updated()
        }
    }

    func refreshBattery() {
        guard running, batteryFlight == nil else { return }
        let token = UUID()
        batteryFlight = token
        deadline(token, isAudio: false)
        batteryQueue.async { [weak self] in
            let snapshot = BatteryReader.read()
            Task { @MainActor [weak self] in
                guard let self, self.running, self.batteryFlight == token else { return }
                self.batteryFlight = nil
                if self.expired.remove(token) == nil { self.battery = snapshot; self.updated() }
            }
        }
    }

    func refreshAudio() {
        guard running else { return }
        guard !audioBusy else { audioPending = true; return }
        guard audioFlight == nil else { audioPending = true; return }
        let epoch = audioEpoch
        let token = UUID()
        audioFlight = token
        deadline(token, isAudio: true)
        audioMonitor.read(changed: { [weak self] in
            Task { @MainActor [weak self] in self?.refreshAudio() }
        }, completion: { [weak self] snapshot in
            Task { @MainActor [weak self] in
                guard let self, self.running, self.audioFlight == token else { return }
                self.audioFlight = nil
                if self.expired.remove(token) == nil && self.audioEpoch == epoch && !self.audioBusy {
                    self.audio = snapshot
                    if let awaiting = self.awaitingAudioVerification, AudioCommandExecutor.matches(awaiting, snapshot: snapshot) {
                        self.awaitingAudioVerification = nil; self.audioActionMessage = nil
                    }
                    self.updated()
                }
                if self.audioPending { self.audioPending = false; self.refreshAudio() }
            }
        })
    }

    var volumeControlEnabled: Bool {
        audio.canSetVolume && (!audioBusy || activeAudioAction?.isVolume == true) && activeAudioPermit?.isValid() != false
    }
    func setVolumeGestureActive(_ active: Bool) {
        volumeGestureActive = active && panelVisible
    }
    func userSetVolume(_ value: Float, device: UInt32) {
        guard running, panelVisible, volumeControlEnabled, audio.defaultID == device,
              AudioSnapshot.validVolume(value) != nil else { return }
        userAudioActionCount += 1
        let action = UserAudioAction.volume(device: device, value: value)
        if audioBusy { pendingVolume = action } else { beginAudioAction(action) }
    }
    func userToggleMute() {
        guard running, panelVisible, !audioBusy, audio.canSetMute, let device = audio.defaultID, let muted = audio.muted else { return }
        userAudioActionCount += 1
        beginAudioAction(.mute(device: device, value: !muted))
    }
    func userSelectOutput(_ device: UInt32) {
        guard running, panelVisible, !audioBusy, audio.outputSwitchWritable, device != audio.defaultID,
              audio.availableOutputs.contains(where: { $0.id == device }) else { return }
        userAudioActionCount += 1
        beginAudioAction(.output(device: device))
    }
    private func beginAudioAction(_ action: UserAudioAction) {
        let token = UUID(), permit = AudioActionPermit()
        audioEpoch &+= 1
        activeAudioToken = token; activeAudioAction = action; activeAudioPermit = permit
        awaitingAudioVerification = nil
        audioActionMessage = nil; audioBusy = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            guard let self, self.running, self.activeAudioToken == token else { return }
            permit.cancel(); self.pendingVolume = nil
            self.audioActionMessage = "Audio operation timed out. Waiting for the system call to return."
            self.audio = AudioSnapshot(reason: "Operation timed out")
            self.updated()
        }
        audioMonitor.performUserAction(action, permit: permit) { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self, self.running, self.activeAudioToken == token else { return }
                self.audio = result.snapshot
                self.audioActionMessage = result.failure?.message
                self.awaitingAudioVerification = result.failure == .notVerified ? action : nil
                self.activeAudioToken = nil; self.activeAudioAction = nil; self.activeAudioPermit = nil
                if permit.isValid(), result.failure != .balanceChanged, let next = self.pendingVolume {
                    self.pendingVolume = nil; self.beginAudioAction(next)
                } else {
                    self.pendingVolume = nil; self.audioBusy = false
                    self.audioPending = false; self.refreshAudio()
                }
                self.updated()
            }
        }
    }
    func setAvailableHeight(_ height: CGFloat) {
        panelHeight = height.isFinite && height > 0 ? min(380, height) : 380
    }
    func openSystemSettings(_ target: SystemSettingsTarget) {
        settingsMessage = SystemSettings.open(target)
        updated()
    }
    private func deadline(_ token: UUID, isAudio: Bool) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            guard let self, self.running, (isAudio ? self.audioFlight : self.batteryFlight) == token else { return }
            self.expired.insert(token)
            if isAudio { self.audio = AudioSnapshot(reason: "Read timed out") }
            else { self.battery = BatterySnapshot(reason: "Read timed out") }
            self.updated()
            // Keep the in-flight slot until the synchronous call actually returns.
        }
    }

    func panel(open: Bool) {
        panelVisible = open
        wifiName.setContext(visible: open, isWiFi: network.kind == .wifi)
        if !open {
            volumeGestureActive = false
            activeAudioPermit?.cancel()
            pendingVolume = nil
        }
        if open { panelOpenCount += 1 } else { panelCloseCount += 1 }
        writeDiagnostics()
    }
    private func updated() { onChange?(); writeDiagnostics() }

    func stop() {
        running = false
        volumeGestureActive = false
        wifiName.stop()
        activeAudioPermit?.cancel(); pendingVolume = nil
        awaitingAudioVerification = nil
        activeAudioToken = nil; activeAudioAction = nil; activeAudioPermit = nil; audioBusy = false
        refreshTimer?.invalidate(); refreshTimer = nil
        pathMonitor?.cancel(); pathMonitor = nil
        if let batterySource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), batterySource, .commonModes)
            CFRunLoopSourceInvalidate(batterySource)
        }
        batterySource = nil
        if let wakeObserver { NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver) }
        wakeObserver = nil
        audioMonitor.stop()
        expired.removeAll()
        onChange = nil
        writeDiagnostics()
        interfaceSnapshot = nil
    }

    // Local development evidence only, a single overwritten file beside the build.
    // No home paths, SSIDs, network addresses, or outgoing connections.
    func writeDiagnostics() {
        #if DEBUG && TRISTATUS_DIAGNOSTICS
        guard Bundle.main.bundleIdentifier == "local.TriStatus" else { return }
        struct Evidence: Encodable {
            let running: Bool
            let wifiName: WiFiNameState.Diagnostic
            let activationPolicy: Int
            let battery: BatterySnapshot
            let network: NetworkSnapshot
            let audio: AudioDiagnostic
            let panelOpenCount: Int
            let panelCloseCount: Int
            let batteryListenerCount: Int
            let networkMonitorCount: Int
            let inFlightBattery: Bool
            let inFlightAudio: Bool
            let interface: PopoverEvidence
            let interfaceCurrent: PopoverObservation?
            let userAudioActionCount: Int
            let audioBusy: Bool
            let audioActionMessage: String?
            let uiSectionEvaluations: [String: Int]
            let panelPositionCount: Int
            let iconAssignmentCount: Int
        }
        let evidence = Evidence(running: running, wifiName: wifiName.diagnostic, activationPolicy: NSApp.activationPolicy().rawValue,
            battery: battery, network: network, audio: AudioDiagnostic(audio), panelOpenCount: panelOpenCount,
            panelCloseCount: panelCloseCount, batteryListenerCount: batterySource == nil ? 0 : 1,
            networkMonitorCount: pathMonitor == nil ? 0 : 1,
            inFlightBattery: batteryFlight != nil, inFlightAudio: audioFlight != nil,
            interface: popoverEvidence, interfaceCurrent: interfaceSnapshot?(),
            userAudioActionCount: userAudioActionCount, audioBusy: audioBusy,
            audioActionMessage: audioActionMessage,
            uiSectionEvaluations: PanelUpdateEvidence.sections,
            panelPositionCount: PanelUpdateEvidence.positions,
            iconAssignmentCount: PanelUpdateEvidence.iconAssignments)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(evidence) {
            let output = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("diagnostics.json")
            try? data.write(to: output, options: .atomic)
        }
        #endif
    }
}
