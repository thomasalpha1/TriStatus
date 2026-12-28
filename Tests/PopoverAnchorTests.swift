import AppKit

@main
struct PopoverAnchorTests {
    static func main() {
        let visible = CGRect(x: 0, y: 60, width: 1512, height: 889)
        let button = CGRect(x: 1278, y: 954.5, width: 32, height: 22)
        let size = CGSize(width: 340, height: 405)
        let normal = PopoverAnchor.frame(contentSize: size, buttonFrame: button, visibleFrame: visible)!
        assert(normal.size == size && normal.midX == button.midX)
        assert(normal.maxY == visible.maxY - 8)
        assert(visible.contains(normal))
        for x in [CGFloat(0), 1500] {
            let frame = PopoverAnchor.frame(contentSize: size,
                buttonFrame: CGRect(x: x, y: 954.5, width: 32, height: 22), visibleFrame: visible)!
            assert(visible.contains(frame))
        }
        let offset = CGVector(dx: -1920, dy: 250)
        let translated = PopoverAnchor.frame(contentSize: size,
            buttonFrame: button.offsetBy(dx: offset.dx, dy: offset.dy),
            visibleFrame: visible.offsetBy(dx: offset.dx, dy: offset.dy))!
        assert(translated == normal.offsetBy(dx: offset.dx, dy: offset.dy))
        let tiny = CGRect(x: 20, y: -200, width: 280, height: 300)
        let clamped = PopoverAnchor.frame(contentSize: size,
            buttonFrame: CGRect(x: 250, y: 100, width: 32, height: 22), visibleFrame: tiny)!
        assert(tiny.contains(clamped))
        assert(PopoverAnchor.frame(contentSize: .zero, buttonFrame: button, visibleFrame: visible) == nil)
        assert(!PanelDismissal.shouldDismiss(point: normal.origin, panelFrame: normal, anchorFrame: button))
        assert(!PanelDismissal.shouldDismiss(point: CGPoint(x: button.midX, y: button.midY), panelFrame: normal, anchorFrame: button))
        assert(PanelDismissal.shouldDismiss(point: CGPoint(x: button.maxX + 35, y: button.midY), panelFrame: normal, anchorFrame: button))
        print("PASS: anchored panel geometry, screen edges, negative origins and outside-click exclusion")
    }
}
