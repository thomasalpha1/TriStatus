import Foundation

@main
struct PopoverLifecycleTests {
    static func main() {
        // Each intent produces ordered UI operations; no clocks or hardware fixtures.
        assert(PanelTransition.commands(.left, shown: false) == [.show])
        assert(PanelTransition.commands(.left, shown: true) == [.close])
        assert(PanelTransition.commands(.right, shown: true) == [.close, .menu])
        assert(PanelTransition.commands(.right, shown: false) == [.close, .menu])
        assert(PanelTransition.commands(.settings, shown: true) == [.close, .settings])
        assert(PanelTransition.commands(.about, shown: true) == [.close, .about])
        assert(PanelTransition.commands(.quit, shown: true) == [.close, .quit])
        assert(PanelTransition.commands(.reopen, shown: false, hasVisibleWindows: true).isEmpty)
        assert(PanelTransition.commands(.reopen, shown: false) == [.show])
        assert(PanelTransition.commands(.reopen, shown: true).isEmpty)
        for intent in [PanelTransition.Intent.left, .right, .reopen] {
            assert(PanelTransition.commands(intent, shown: false, menuTracking: true).isEmpty)
        }
        for intent in [PanelTransition.Intent.left, .right, .reopen, .settings, .about, .quit] {
            assert(PanelTransition.commands(intent, shown: false, terminating: true).isEmpty)
        }
        var shown = false
        for _ in 0..<100 {
            for operation in PanelTransition.commands(.left, shown: shown) {
                if operation == .show { shown = true }
                if operation == .close { shown = false }
            }
        }
        assert(!shown)
        var evidence = PopoverEvidence()
        for i in 0..<64 {
            evidence.append(PopoverObservation(event: String(i), uptime: Double(i), shown: false,
                windowVisible: false, windowKey: false, appActive: false, menuTracking: false,
                settingsVisible: false, aboutVisible: false))
        }
        assert(evidence.observations.count == 32)
        assert(evidence.observations.first?.event == "32")
        assert(evidence.observations.last?.event == "63")
        print("PASS: panel transitions, menu/window exclusion, termination gate, 100 toggles")
        print("PASS: bounded local lifecycle evidence (32 records)")
    }
}
