import Foundation

@main
struct StateTests {
    static func main() {
        // Missing/invalid hardware values must stay unknown, never masquerade as zero.
        assert(BatterySnapshot.percentage(current: nil, maximum: 100) == nil)
        assert(BatterySnapshot.percentage(current: 80, maximum: 0) == nil)
        assert(BatterySnapshot.percentage(current: -1, maximum: 100) == nil)
        assert(BatterySnapshot.percentage(current: 80, maximum: 100) == 80)
        assert(BatterySnapshot.percentage(current: 150, maximum: 100) == 100)
        assert(AudioSnapshot.validVolume(.nan) == nil)
        assert(AudioSnapshot.validVolume(-0.1) == nil)
        assert(AudioSnapshot.validVolume(1.1) == nil)
        assert(AudioSnapshot.validVolume(nil) == nil)
        assert(AudioSnapshot.validVolume(0) == 0)
        assert(AudioSnapshot.dotCount(volume: nil, muted: nil) == nil)
        assert(AudioSnapshot.dotCount(volume: 0.8, muted: true) == 0)
        assert(AudioSnapshot.dotCount(volume: 0, muted: false) == 0)
        assert(AudioSnapshot.dotCount(volume: 0.01, muted: false) == 1)
        assert(AudioSnapshot.dotCount(volume: 0.25, muted: false) == 1)
        assert(AudioSnapshot.dotCount(volume: 0.25001, muted: false) == 2)
        assert(AudioSnapshot.dotCount(volume: 0.5, muted: false) == 2)
        assert(AudioSnapshot.dotCount(volume: 0.50001, muted: false) == 3)
        assert(AudioSnapshot.dotCount(volume: 0.75, muted: false) == 3)
        assert(AudioSnapshot.dotCount(volume: 0.75001, muted: false) == 4)
        assert(AudioSnapshot.dotCount(volume: 1, muted: false) == 4)
        assert(NetworkSnapshot.classify(available: false, wifi: true, ethernet: false) == .offline)
        assert(NetworkSnapshot.classify(available: true, wifi: true, ethernet: false) == .wifi)
        assert(NetworkSnapshot.classify(available: true, wifi: false, ethernet: true) == .ethernet)
        assert(NetworkSnapshot.classify(available: true, wifi: true, ethernet: true) == .other)
        assert(NetworkSnapshot.classify(available: true, wifi: false, ethernet: false) == .other)
        assert(AudioSnapshot.bluetooth(transport: 0x626c7565) == true)
        assert(AudioSnapshot.bluetooth(transport: 0x626c6561) == true)
        assert(AudioSnapshot.bluetooth(transport: 0x626c746e) == false)
        assert(AudioSnapshot.bluetooth(transport: 0x67727570) == nil)
        assert(AudioSnapshot.bluetooth(transport: nil) == nil)
        print("PASS: 31 state boundary assertions, including all four-dot thresholds")
    }
}
