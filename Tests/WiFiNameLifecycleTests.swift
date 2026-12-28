import Foundation

final class FakeSSID: @unchecked Sendable {
    let release = DispatchSemaphore(value: 0)
    private let lock = NSLock()
    private var count = 0
    var calls: Int { lock.lock(); defer { lock.unlock() }; return count }
    func read() -> String? {
        lock.lock(); count += 1; let ordinal = count; lock.unlock()
        if ordinal == 1 { _ = release.wait(timeout: .now() + 2) }
        return "Synthetic network \(ordinal)"
    }
}
@MainActor final class PermissionStub { var value = WiFiPermission.denied }

@main struct WiFiNameLifecycleTests {
    @MainActor static func wait(_ condition: () -> Bool) {
        let limit = Date().addingTimeInterval(1)
        while !condition() && Date() < limit { _ = RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.005)) }
        assert(condition(), "SSID state did not settle")
    }
    @MainActor static func main() {
        let backend = FakeSSID()
        let permission = PermissionStub()
        let state = WiFiNameState(reader: { backend.read() }, permissionProvider: { permission.value }, timeout: 0.03)
        state.setContext(visible: true, isWiFi: true)
        state.refresh()
        assert(backend.calls == 0 && state.ssid == nil, "Denied permission must not read SSID")
        permission.value = .authorized; state.refreshAuthorization()
        wait { backend.calls == 1 }
        wait { !state.loading }
        assert(state.ssid == nil && state.diagnostic.inFlight == 1)
        for _ in 0..<20 { state.refresh() }
        assert(backend.calls == 1)
        state.setContext(visible: false, isWiFi: true)
        backend.release.signal()
        wait { state.diagnostic.inFlight == 0 }
        assert(state.acceptedReads == 0 && state.ssid == nil)
        state.setContext(visible: true, isWiFi: true)
        wait { state.acceptedReads == 1 }
        assert(state.ssid == "Synthetic network 2")
        permission.value = .denied; state.refreshAuthorization()
        assert(state.ssid == nil)
        state.refresh()
        assert(backend.calls == 2)
        permission.value = .authorized; state.refreshAuthorization()
        wait { state.acceptedReads == 2 }
        state.setContext(visible: true, isWiFi: false)
        assert(state.ssid == nil && backend.calls == 3)
        state.stop()
        _ = RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.1))
        assert(backend.calls == 3, "No timer or background sampling after hide/stop")
        print("PASS: fake-only SSID denial, authorization, timeout, no queued growth, close/revoke clearing and recovery")
    }
}
