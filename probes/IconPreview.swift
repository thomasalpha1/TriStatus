import AppKit

// Pure rendering only. Synthetic values are labelled; no system readers or writers are linked.
@main struct IconPreview {
    @MainActor static func main() throws {
        guard CommandLine.arguments.count == 2 else { return }
        let destination = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        let width = 920, height = 430, scale = 2
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width * scale, pixelsHigh: height * scale,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = context
        context.cgContext.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
        NSColor(white: 0.95, alpha: 1).setFill(); NSRect(x: 0, y: 0, width: width, height: height).fill()
        func text(_ value: String, x: CGFloat, y: CGFloat, size: CGFloat, color: NSColor) {
            (value as NSString).draw(at: .init(x: x, y: y), withAttributes: [.font: NSFont.systemFont(ofSize: size), .foregroundColor: color])
        }
        text("TriStatus 0.3.3  |  Vector icon preview", x: 20, y: 400, size: 17, color: .black)
        text("SYNTHETIC RENDER - not system readings. Top: 24 pt / bottom: 3x enlargement.", x: 20, y: 377, size: 12, color: .darkGray)
        let examples: [(String, Double?, Bool, NetworkSnapshot.Kind, Float?, Bool, Bool)] = [
            ("100% / 4 dots", 100, false, .wifi, 1, false, false),
            ("50% / 2 dots", 50, false, .wifi, 0.5, false, false),
            ("Low: 20%", 20, false, .wifi, 0.25, false, false),
            ("Charging", 80, true, .wifi, 0.75, false, false),
            ("Bluetooth", 80, false, .wifi, 0.75, false, true),
            ("Ethernet", 80, false, .ethernet, 0.5, false, false),
            ("Offline", 80, false, .offline, 0.5, false, false),
            ("Mute / zero", 80, false, .wifi, 0, true, false),
            ("Unknown", nil, false, .unavailable, nil, false, false)
        ]
        for (row, appearanceName) in [NSAppearance.Name.aqua, .darkAqua].enumerated() {
            let appearance = NSAppearance(named: appearanceName)!
            let bottom = CGFloat(row == 0 ? 190 : 10)
            let dark = row == 1
            NSColor(white: dark ? 0.13 : 0.9, alpha: 1).setFill()
            NSBezierPath(roundedRect: NSRect(x: 10, y: bottom, width: 900, height: 176), xRadius: 10, yRadius: 10).fill()
            for (index, example) in examples.enumerated() {
                let (label, percent, charging, network, volume, muted, bluetooth) = example
                var audio = AudioSnapshot(volume: volume, muted: muted)
                if bluetooth {
                    audio.defaultID = 1
                    audio.devices = [.init(id: 1, name: "Synthetic Bluetooth", transport: 0x626c7565, alive: true, eligible: true)]
                }
                let snapshot = StatusIconSnapshot(battery: .init(percent: percent, charging: charging), network: .init(kind: network), audio: audio, colorBluetooth: true)
                let icon = StatusIcon.image(snapshot: snapshot, appearance: appearance)
                let x = CGFloat(24 + index * 99)
                icon.draw(in: NSRect(x: x + 25, y: bottom + 123, width: 24, height: 24))
                icon.draw(in: NSRect(x: x + 1, y: bottom + 39, width: 72, height: 72))
                text(label, x: x - 3, y: bottom + 16, size: 10, color: dark ? .white : .black)
                if index == 0 && row == 1 {
                    let rep = icon.representations.compactMap { $0 as? NSBitmapImageRep }.first { $0.pixelsWide == 72 }!
                    try rep.representation(using: .png, properties: [:])!.write(to: destination.appendingPathComponent("icon-033-dark-3x.png"))
                }
            }
        }
        NSGraphicsContext.restoreGraphicsState()
        try bitmap.representation(using: .png, properties: [:])!.write(to: destination.appendingPathComponent("icon-preview-033.png"))
        print("PREVIEW: icon-preview-033.png (synthetic, no hardware access)")
    }
}
