import AppKit

struct StatusIconSnapshot: Equatable {
    let percent: Double?
    let charging: Bool
    let networkSymbol: String
    let dots: Int?
    let blue: Bool
    init(battery: BatterySnapshot, network: NetworkSnapshot, audio: AudioSnapshot, colorBluetooth: Bool) {
        percent = battery.percent.flatMap { $0.isFinite && (0...100).contains($0) ? $0 : nil }
        charging = battery.charging == true
        networkSymbol = network.symbol
        dots = AudioSnapshot.dotCount(volume: audio.volume, muted: audio.muted)
        blue = colorBluetooth && audio.isBluetooth == true
    }
}

@MainActor enum StatusIcon {
    static let size = NSSize(width: 24, height: 24)
    struct Key: Equatable {
        let snapshot: StatusIconSnapshot
        let appearance: NSAppearance.Name
        let foreground: NSColor
        let pointSize: CGFloat
    }
    static func key(snapshot: StatusIconSnapshot, appearance: NSAppearance, pointSize: CGFloat = 24) -> Key {
        var foreground = NSColor.labelColor
        appearance.performAsCurrentDrawingAppearance {
            foreground = NSColor.labelColor.usingColorSpace(.deviceRGB) ?? .labelColor
        }
        return Key(snapshot: snapshot, appearance: appearance.name, foreground: foreground, pointSize: pointSize)
    }
    static func displaySize(availableHeight: CGFloat) -> CGFloat {
        min(size.height, availableHeight.isFinite && availableHeight > 0 ? availableHeight : size.height)
    }
    static func itemWidth(displaySize: CGFloat) -> CGFloat { displaySize + 8 }
    static func image(snapshot: StatusIconSnapshot, appearance: NSAppearance, pointSize: CGFloat = 24) -> NSImage {
        let foreground = key(snapshot: snapshot, appearance: appearance).foreground
        let size = NSSize(width: pointSize, height: pointSize)
        let image = NSImage(size: size)
        // All representations are drawn from the same point-based vector geometry.
        for scale in 1...3 {
            let pixels = Int((pointSize * CGFloat(scale)).rounded(.up))
            guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: 0, bitsPerPixel: 0), let context = NSGraphicsContext(bitmapImageRep: rep) else { continue }
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            context.cgContext.scaleBy(x: CGFloat(pixels) / 24, y: CGFloat(pixels) / 24)
            appearance.performAsCurrentDrawingAppearance { draw(snapshot, foreground: foreground) }
            NSGraphicsContext.restoreGraphicsState()
            rep.size = size
            image.addRepresentation(rep)
        }
        image.isTemplate = false // Keep semantic foreground, battery red/green and audio blue independent.
        return image
    }
    private static func arc(progress: CGFloat) -> NSBezierPath {
        let path = NSBezierPath()
        // Reference silhouette: 240-degree arc and a symmetric 120-degree bottom gap.
        path.appendArc(withCenter: NSPoint(x: 12, y: 12), radius: 9.3,
                       startAngle: 210, endAngle: 210 - 240 * progress, clockwise: true)
        path.lineWidth = 1.55
        path.lineCapStyle = .round
        return path
    }
    private static func draw(_ snapshot: StatusIconSnapshot, foreground: NSColor) {
        let lowBattery = snapshot.percent.map { $0 <= 20 } == true
        // At 0% there is no progress segment; a red track still signals low battery.
        (lowBattery ? NSColor.systemRed : foreground).withAlphaComponent(lowBattery ? 0.32 : 0.22).setStroke()
        arc(progress: 1).stroke()
        if let percent = snapshot.percent, percent > 0 {
            let color = percent <= 20 ? NSColor.systemRed : (snapshot.charging ? NSColor.systemGreen : foreground)
            color.setStroke()
            arc(progress: CGFloat(percent / 100)).stroke()
        }
        if snapshot.networkSymbol == "wifi" {
            foreground.setStroke(); foreground.setFill()
            // Rounded, symmetric bands and a small rounded wedge, matching the reference.
            for (left, right, y, crest) in [(8.15, 15.85, 12.95, 15.7), (9.7, 14.3, 11.35, 12.95)] {
                let band = NSBezierPath()
                band.move(to: NSPoint(x: left, y: y))
                band.curve(to: NSPoint(x: right, y: y),
                           controlPoint1: NSPoint(x: 10.3, y: crest), controlPoint2: NSPoint(x: 13.7, y: crest))
                band.lineWidth = 1.35; band.lineCapStyle = .round; band.stroke()
            }
            let tip = NSBezierPath()
            tip.move(to: NSPoint(x: 11.05, y: 9.85))
            tip.curve(to: NSPoint(x: 12.95, y: 9.85), controlPoint1: NSPoint(x: 11.3, y: 10.5), controlPoint2: NSPoint(x: 12.7, y: 10.5))
            tip.curve(to: NSPoint(x: 12.15, y: 8.9), controlPoint1: NSPoint(x: 13.05, y: 9.6), controlPoint2: NSPoint(x: 12.5, y: 9.2))
            tip.curve(to: NSPoint(x: 11.85, y: 8.9), controlPoint1: NSPoint(x: 12.05, y: 8.8), controlPoint2: NSPoint(x: 11.95, y: 8.8))
            tip.curve(to: NSPoint(x: 11.05, y: 9.85), controlPoint1: NSPoint(x: 11.5, y: 9.2), controlPoint2: NSPoint(x: 10.95, y: 9.6))
            tip.close(); tip.fill()
        } else {
            drawSymbol(snapshot.networkSymbol, foreground: foreground)
        }
        let centers: [NSPoint] = [.init(x: 7.15, y: 3.75), .init(x: 10.4, y: 2.5),
                                  .init(x: 13.6, y: 2.5), .init(x: 16.85, y: 3.75)]
        for (index, center) in centers.enumerated() {
            let dot = NSBezierPath(ovalIn: NSRect(x: center.x - 1, y: center.y - 1, width: 2, height: 2))
            let color = snapshot.blue ? NSColor.systemBlue : foreground
            if let count = snapshot.dots {
                color.withAlphaComponent(index < count ? 1 : 0.22).setFill(); dot.fill()
            } else {
                color.withAlphaComponent(0.6).setStroke(); dot.lineWidth = 0.5; dot.stroke()
            }
        }
    }
    private static func drawSymbol(_ name: String, foreground: NSColor) {
        guard let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 9, weight: .semibold)) else { return }
        let rect = NSRect(x: 7.6, y: 8, width: 8.8, height: 8)
        // Resolve color explicitly; a raw template symbol becomes black in a colored composite.
        let tinted = NSImage(size: rect.size, flipped: false) { bounds in
            symbol.draw(in: bounds)
            foreground.setFill(); bounds.fill(using: .sourceIn)
            return true
        }
        tinted.draw(in: rect)
    }
}
