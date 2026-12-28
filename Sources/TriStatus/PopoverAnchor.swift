import AppKit

enum PopoverAnchor {
    static func frame(contentSize: CGSize, buttonFrame: CGRect, visibleFrame: CGRect) -> CGRect? {
        guard contentSize.width.isFinite, contentSize.height.isFinite,
              contentSize.width > 0, contentSize.height > 0,
              visibleFrame.width > 0, visibleFrame.height > 0 else { return nil }
        // Inputs are AppKit screen points, after converting from the actual status button.
        let top = min(buttonFrame.minY, visibleFrame.maxY) - 8
        guard top > visibleFrame.minY else { return nil }
        let size = CGSize(width: min(contentSize.width, visibleFrame.width),
                          height: min(contentSize.height, top - visibleFrame.minY))
        let x = min(max(buttonFrame.midX - size.width / 2, visibleFrame.minX), visibleFrame.maxX - size.width)
        return CGRect(x: x, y: top - size.height, width: size.width, height: size.height)
    }
}

enum PanelDismissal {
    static func shouldDismiss(point: CGPoint, panelFrame: CGRect, anchorFrame: CGRect) -> Bool {
        !panelFrame.contains(point) && !anchorFrame.contains(point)
    }
}
