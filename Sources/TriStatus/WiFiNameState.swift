import AppKit
import Combine
import CoreLocation
import CoreWLAN

@MainActor
final class WiFiNameState: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var ssid: String?
    @Published private(set) var permission: WiFiPermission = .notDetermined
    @Published private(set) var loading = false
    @Published private(set) var askedForLocation = false
    @Published private(set) var requestPending = false
    private var visible = false
    private var isWiFi = false
    private var location: CLLocationManager?
    private var gate = SSIDReadGate()
    private var deadline: DispatchWorkItem?
    private var refreshWhenFree = false
    private let queue = DispatchQueue(label: "TriStatus.ssid", qos: .utility)
    private let reader: @Sendable () -> String?
    private let permissionProvider: (@MainActor () -> WiFiPermission)?
    private let timeout: TimeInterval
    private(set) var startedReads = 0
    private(set) var acceptedReads = 0
    var onChange: (() -> Void)?

    init(reader: @escaping @Sendable () -> String? = { CWWiFiClient.shared().interface()?.ssid() },
         permissionProvider: (@MainActor () -> WiFiPermission)? = nil, timeout: TimeInterval = 4) {
        self.reader = reader; self.permissionProvider = permissionProvider; self.timeout = timeout
        super.init()
    }
    private var eligible: Bool { visible && isWiFi && permission.canRead }
    func setContext(visible: Bool, isWiFi: Bool) {
        self.visible = visible; self.isWiFi = isWiFi
        if !visible { requestPending = false }
        if visible && isWiFi {
            if permissionProvider == nil && location == nil {
                let manager = CLLocationManager(); location = manager; manager.delegate = self
            }
            permission = readPermission()
        }
        resetReadContext()
    }
    private func resetReadContext() {
        deadline?.cancel(); deadline = nil
        gate.update(active: eligible)
        ssid = nil; loading = false; refreshWhenFree = false
        if eligible { refresh() }
        onChange?()
    }
    func refresh() {
        guard eligible else { return }
        guard let ticket = gate.begin() else { refreshWhenFree = true; return }
        refreshWhenFree = false; loading = true
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.gate.expire(ticket) else { return }
            self.loading = false; self.ssid = nil; self.onChange?()
        }
        deadline = work
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout, execute: work)
        startedReads += 1
        let reader = self.reader
        queue.async { [weak self] in
            let name = reader()
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.gate.finish(ticket) {
                    self.deadline?.cancel(); self.deadline = nil; self.loading = false
                    self.ssid = name.flatMap { $0.isEmpty ? nil : $0 }; self.acceptedReads += 1
                }
                if self.refreshWhenFree && self.eligible { self.refresh() }
                self.onChange?()
            }
        }
        onChange?()
    }
    private func readPermission() -> WiFiPermission {
        if let permissionProvider { return permissionProvider() }
        switch location?.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: return .authorized
        case .denied: return .denied
        case .restricted: return .restricted
        case .notDetermined: return .notDetermined
        default: return .unavailable
        }
    }
    func requestSSIDAccess() {
        guard WiFiPermission.shouldRequest(visible: visible, wifi: isWiFi, status: readPermission(), requestPending: requestPending),
              let location else { return }
        askedForLocation = true; requestPending = true
        location.requestWhenInUseAuthorization() // Explicit button only; never requests coordinates.
        onChange?()
    }
    func refreshAuthorization() {
        requestPending = false
        let next = readPermission()
        guard next != permission else { return }
        permission = next; resetReadContext()
    }
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor [weak self] in self?.refreshAuthorization() }
    }
    func stop() {
        setContext(visible: false, isWiFi: false)
        location?.delegate = nil; location = nil; onChange = nil
    }
    struct Diagnostic: Encodable {
        let visible: Bool
        let isWiFi: Bool
        let permission: WiFiPermission
        let askedForLocation: Bool
        let ssidAvailable: Bool
        let inFlight: Int
        let loading: Bool
        let startedReads: Int
        let acceptedReads: Int
    }
    var diagnostic: Diagnostic {
        Diagnostic(visible: visible, isWiFi: isWiFi, permission: permission, askedForLocation: askedForLocation,
                   ssidAvailable: ssid != nil, inFlight: gate.inFlightCount, loading: loading,
                   startedReads: startedReads, acceptedReads: acceptedReads)
    }
}
