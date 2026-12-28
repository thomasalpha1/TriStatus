import Foundation

@main struct WiFiNameTests {
    static func main() {
        assert(!WiFiPermission.denied.canRead)
        assert(!WiFiPermission.notDetermined.canRead)
        assert(WiFiPermission.authorized.canRead)
        assert(!WiFiPermission.shouldRequest(visible: false, wifi: true, status: .notDetermined, requestPending: false))
        assert(!WiFiPermission.shouldRequest(visible: true, wifi: false, status: .notDetermined, requestPending: false))
        assert(!WiFiPermission.shouldRequest(visible: true, wifi: true, status: .denied, requestPending: false))
        assert(!WiFiPermission.shouldRequest(visible: true, wifi: true, status: .notDetermined, requestPending: true))
        assert(WiFiPermission.shouldRequest(visible: true, wifi: true, status: .notDetermined, requestPending: false))
        var gate = SSIDReadGate()
        assert(gate.begin() == nil)
        gate.update(active: true)
        let first = gate.begin()!
        assert(gate.begin() == nil)
        assert(gate.expire(first))
        assert(gate.begin() == nil, "Timeout must not free a blocked system read slot")
        assert(!gate.finish(first))
        let revoked = gate.begin()!
        gate.update(active: false)
        assert(!gate.finish(revoked) && gate.begin() == nil)
        for _ in 0..<100 {
            gate.update(active: true)
            let old = gate.begin()!
            gate.update(active: false); gate.update(active: true)
            assert(gate.begin() == nil)
            assert(!gate.finish(old))
            let fresh = gate.begin()!
            assert(gate.finish(fresh) && !gate.finish(fresh))
        }
        let a = gate.begin()!
        assert(gate.finish(a))
        let b = gate.begin()!
        assert(a != b, "Each read needs a unique ticket, even in one panel session")
        assert(!gate.finish(a) && gate.finish(b), "A duplicate old completion cannot finish a newer read")
        assert(gate.inFlightCount == 0)
        print("PASS: SSID permission policy, single flight, timeout, revoke/close, stale results and 100 sessions")
    }
}
