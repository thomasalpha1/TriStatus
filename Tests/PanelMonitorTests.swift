import AppKit

@main
struct PanelMonitorTests {
    @MainActor static func main() {
        var live = Set<ObjectIdentifier>()
        var globalCallbacks: [() -> Void] = []
        var removed = 0
        let hooks = MouseMonitorHooks(addGlobal: { callback in
            globalCallbacks.append(callback)
            let token = NSObject(); live.insert(ObjectIdentifier(token)); return token
        }, addLocal: { _ in
            let token = NSObject(); live.insert(ObjectIdentifier(token)); return token
        }, remove: { token in
            assert(live.remove(ObjectIdentifier(token as AnyObject)) != nil)
            removed += 1
        })
        let monitors = PanelMouseMonitors(hooks: hooks)
        var dismissals = 0
        for _ in 0..<100 {
            monitors.start(onGlobal: { dismissals += 1 }, onLocal: { _ in })
            monitors.start(onGlobal: { dismissals += 1 }, onLocal: { _ in })
            assert(monitors.count == 2 && live.count == 2)
            globalCallbacks.last!()
            monitors.stop()
            monitors.stop()
            assert(monitors.count == 0 && live.isEmpty)
            globalCallbacks.last!() // An already-dispatched callback from the closed session must be inert.
        }
        assert(dismissals == 100 && removed == 200)
        monitors.start(onGlobal: { dismissals += 1 }, onLocal: { _ in })
        globalCallbacks[0]() // A prior session cannot close the newly opened panel.
        assert(dismissals == 100)
        monitors.stop()
        print("PASS: 100 monitor sessions, no duplicate registration, full removal and stale-callback isolation")
    }
}
