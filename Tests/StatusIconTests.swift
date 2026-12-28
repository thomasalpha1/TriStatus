import AppKit

@main struct StatusIconTests {
    @MainActor static func bitmap(_ image: NSImage, scale: Int) -> NSBitmapImageRep {
        let rep = image.representations.compactMap { $0 as? NSBitmapImageRep }.first { $0.pixelsWide == 24 * scale }
        assert(rep != nil, "24 pt icon needs explicit 1x/2x/3x representations")
        return rep!
    }
    @MainActor static func color(_ rep: NSBitmapImageRep, area: CGRect) -> (CGFloat, CGFloat, CGFloat) {
        let scale = CGFloat(rep.pixelsWide) / 24
        var rgb = [CGFloat](repeating: 0, count: 3), alpha: CGFloat = 0
        for y in Int(area.minY * scale)..<Int(area.maxY * scale) {
            for x in Int(area.minX * scale)..<Int(area.maxX * scale) {
                let c = rep.colorAt(x: x, y: y)!.usingColorSpace(.deviceRGB)!
                rgb[0] += c.redComponent * c.alphaComponent
                rgb[1] += c.greenComponent * c.alphaComponent
                rgb[2] += c.blueComponent * c.alphaComponent
                alpha += c.alphaComponent
            }
        }
        assert(alpha > 0.5, "Test region must contain actual drawn pixels")
        return (rgb[0] / alpha, rgb[1] / alpha, rgb[2] / alpha)
    }
    @MainActor static func main() {
        let battery = BatterySnapshot(percent: 80)
        // System-scaled sizes keeps 1x/2x/3x vector representations and a clear edge.
        for size in [20, 22, 24] {
            for name in [NSAppearance.Name.aqua, .darkAqua] {
                let appearance = NSAppearance(named: name)!
                let snapshot = StatusIconSnapshot(battery: battery, network: .init(kind: .wifi),
                    audio: .init(volume: 0.8, muted: false), colorBluetooth: true)
                let image = StatusIcon.image(snapshot: snapshot, appearance: appearance, pointSize: CGFloat(size))
                assert(image.size == NSSize(width: size, height: size))
                for scale in 1...3 {
                    let rep = image.representations.compactMap { $0 as? NSBitmapImageRep }.first { $0.pixelsWide == size * scale }!
                    for x in 0..<rep.pixelsWide {
                        assert(rep.colorAt(x: x, y: 0)!.alphaComponent < 0.02)
                        assert(rep.colorAt(x: x, y: rep.pixelsHigh - 1)!.alphaComponent < 0.02)
                    }
                    for y in 0..<rep.pixelsHigh {
                        assert(rep.colorAt(x: 0, y: y)!.alphaComponent < 0.02)
                        assert(rep.colorAt(x: rep.pixelsWide - 1, y: y)!.alphaComponent < 0.02)
                    }
                }
                assert(StatusIcon.key(snapshot: snapshot, appearance: appearance, pointSize: CGFloat(size)) !=
                       StatusIcon.key(snapshot: snapshot, appearance: appearance, pointSize: CGFloat(size + 1)))
            }
        }
        var audio = AudioSnapshot(volume: 0.4, muted: false)
        let networks: [NetworkSnapshot.Kind] = [.wifi, .ethernet, .offline]
        for name in [NSAppearance.Name.aqua, .darkAqua, .vibrantDark, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua] {
            let appearance = NSAppearance(named: name)!
            var expected = NSColor.clear
            appearance.performAsCurrentDrawingAppearance { expected = NSColor.labelColor.usingColorSpace(.deviceRGB)! }
            for network in networks {
                let snapshot = StatusIconSnapshot(battery: battery, network: NetworkSnapshot(kind: network), audio: audio, colorBluetooth: true)
                let image = StatusIcon.image(snapshot: snapshot, appearance: appearance)
                assert(image.size == NSSize(width: 24, height: 24))
                assert(!image.isTemplate, "A colored composite must not flatten its palette")
                for scale in 1...3 {
                    let rep = bitmap(image, scale: scale)
                    let center = color(rep, area: CGRect(x: 8, y: 8, width: 8, height: 8))
                    assert(abs(center.0 - expected.redComponent) < 0.08)
                    assert(abs(center.1 - expected.greenComponent) < 0.08)
                    assert(abs(center.2 - expected.blueComponent) < 0.08)
                    // The bottom center is open; dots are lower and offset from center.
                    for y in (17 * scale)..<(19 * scale) {
                        for x in (11 * scale)..<(13 * scale) {
                            assert(rep.colorAt(x: x, y: y)!.alphaComponent < 0.02, "Ring must keep its bottom opening")
                        }
                    }
                    // Four circles form four distinct runs through the lower area.
                    var occupied = [Bool](repeating: false, count: rep.pixelsWide)
                    for y in (19 * scale)..<rep.pixelsHigh {
                        for x in 0..<rep.pixelsWide where rep.colorAt(x: x, y: y)!.alphaComponent > 0.08 { occupied[x] = true }
                    }
                    let runs = occupied.enumerated().filter { $0.element && ($0.offset == 0 || !occupied[$0.offset - 1]) }.count
                    assert(runs == 4, "Bottom layout must contain exactly four distinct dots")
                }
            }
        }
        let appearance = NSAppearance(named: .darkAqua)!
        let first = StatusIconSnapshot(battery: battery, network: NetworkSnapshot(kind: .wifi), audio: audio, colorBluetooth: true)
        audio.volume = 0.39
        let sameDots = StatusIconSnapshot(battery: battery, network: NetworkSnapshot(kind: .wifi), audio: audio, colorBluetooth: true)
        assert(StatusIcon.key(snapshot: first, appearance: appearance) == StatusIcon.key(snapshot: sameDots, appearance: appearance))
        audio.volume = 0.61
        let moreDots = StatusIconSnapshot(battery: battery, network: NetworkSnapshot(kind: .wifi), audio: audio, colorBluetooth: true)
        assert(first != moreDots)
        assert(StatusIcon.key(snapshot: first, appearance: appearance) != StatusIcon.key(snapshot: first, appearance: NSAppearance(named: .aqua)!))
        audio.defaultID = 1
        audio.devices = [AudioDeviceSnapshot(id: 1, name: "Synthetic Bluetooth", transport: 0x626c7565, alive: true, eligible: true)]
        let blue = StatusIconSnapshot(battery: battery, network: NetworkSnapshot(kind: .wifi), audio: audio, colorBluetooth: true)
        let dots = color(bitmap(StatusIcon.image(snapshot: blue, appearance: appearance), scale: 3), area: CGRect(x: 6, y: 19, width: 12, height: 5))
        assert(dots.2 > dots.0 + 0.2, "Bluetooth dots must keep their independent blue color")
        assert(blue != moreDots)
        var quietAudio = audio
        quietAudio.volume = 0; quietAudio.muted = false
        let zero = StatusIconSnapshot(battery: battery, network: .init(kind: .wifi), audio: quietAudio, colorBluetooth: true)
        quietAudio.volume = 0.9; quietAudio.muted = true
        let muted = StatusIconSnapshot(battery: battery, network: .init(kind: .wifi), audio: quietAudio, colorBluetooth: true)
        assert(zero.dots == 0 && muted.dots == 0)
        assert(zero == muted, "Muted and zero have the same four dim dots, not a fabricated nonzero level")
        let chargingKey = StatusIconSnapshot(battery: .init(percent: 80, charging: true), network: .init(kind: .wifi), audio: audio, colorBluetooth: true)
        assert(chargingKey != blue, "Charging changes the image even when percentage does not")
        let empty = StatusIconSnapshot(battery: .init(percent: 0), network: .init(kind: .wifi), audio: audio, colorBluetooth: true)
        let emptyTrack = color(bitmap(StatusIcon.image(snapshot: empty, appearance: appearance), scale: 3), area: CGRect(x: 1, y: 9, width: 3, height: 6))
        assert(emptyTrack.0 > emptyTrack.1 + 0.2, "Even at zero, the low-battery track must stay red")
        for (percent, charging, red) in [(20.0, false, true), (19.0, true, true), (80.0, true, false)] {
            let snapshot = StatusIconSnapshot(battery: BatterySnapshot(percent: percent, charging: charging), network: NetworkSnapshot(kind: .wifi), audio: audio, colorBluetooth: true)
            let rep = bitmap(StatusIcon.image(snapshot: snapshot, appearance: appearance), scale: 3)
            var warningPixels = 0
            for y in 0..<(18 * 3) { for x in 0..<(24 * 3) {
                let c = rep.colorAt(x: x, y: y)!.usingColorSpace(.deviceRGB)!
                if c.alphaComponent > 0.7 && (red ? c.redComponent > c.greenComponent + 0.2 : c.greenComponent > c.redComponent + 0.2) { warningPixels += 1 }
            } }
            assert(warningPixels > 5, "Low-battery red takes priority, otherwise charging is green")
        }
        print("PASS: fixed 24 pt with 20/22 pt system scaling, no clipping, 24 pt detailed palette, 1x/2x/3x, five appearances, 3 network symbols, open arc, four dots, low/charging/blue colors and cache keys")
    }
}
