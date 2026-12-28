import AppKit

@MainActor private final class ScrollReceiver: NSResponder {
    var events = 0
    override func scrollWheel(with event: NSEvent) { events += 1 }
}
@MainActor private final class SliderTarget: NSObject {
    var actions = 0
    @objc func changed(_ sender: NSSlider) { actions += 1 }
}
@MainActor private final class PageScrollReceiver: NSScrollView {
    var events = 0
    override func scrollWheel(with event: NSEvent) { events += 1 }
}
@main struct VolumeSliderTests {
    @MainActor static func main() {
        NSApplication.shared.setActivationPolicy(.accessory)
        let slider = PageScrollSlider()
        let receiver = ScrollReceiver(), target = SliderTarget()
        slider.nextResponder = receiver; slider.target = target; slider.action = #selector(SliderTarget.changed(_:))
        slider.minValue = 0; slider.maxValue = 1; slider.doubleValue = 0.6
        // Local events only; never posted to the OS or sent to a real audio control.
        for delta in [-80, -1, 1, 80] {
            let cg = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: Int32(delta), wheel2: 0, wheel3: 0)!
            let event = NSEvent(cgEvent: cg)!
            slider.scrollWheel(with: event)
            assert(slider.doubleValue == 0.6 && target.actions == 0)
        }
        assert(receiver.events == 4, "Wheel events must reach the page responder")
        let page = PageScrollReceiver(frame: NSRect(x: 0, y: 0, width: 300, height: 120))
        let document = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 600))
        page.documentView = document; document.addSubview(slider)
        assert(slider.enclosingScrollView === page)
        for units in [CGScrollEventUnit.pixel, .line] {
            for delta in [-5, 5] {
                let cg = CGEvent(scrollWheelEvent2Source: nil, units: units, wheelCount: 1, wheel1: Int32(delta), wheel2: 0, wheel3: 0)!
                slider.scrollWheel(with: NSEvent(cgEvent: cg)!)
                assert(slider.doubleValue == 0.6 && target.actions == 0)
            }
        }
        assert(page.events == 4, "Both pixel and line input must reach the enclosing scroll view")
        slider.isEnabled = false
        let disabledWheel = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: 1, wheel2: 0, wheel3: 0)!
        slider.scrollWheel(with: NSEvent(cgEvent: disabledWheel)!)
        assert(page.events == 5 && target.actions == 0 && slider.doubleValue == 0.6)
        slider.isEnabled = true
        slider.doubleValue = 0.7
        assert(slider.sendAction(slider.action, to: slider.target))
        assert(target.actions == 1, "Explicit slider actions still work")
        print("PASS: native slider forwards wheel without value changes/actions; explicit slider action preserved")
    }
}
