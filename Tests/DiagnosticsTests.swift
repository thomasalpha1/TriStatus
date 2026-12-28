import Foundation

@main struct DiagnosticsTests {
    static func main() throws {
        var snapshot = AudioSnapshot()
        snapshot.defaultID = 42
        snapshot.devices = [.init(id: 42, name: "PRIVATE_AUDIO_NAME", transport: 0x626c7565, alive: true, eligible: true)]
        snapshot.volume = 0.5; snapshot.muted = false; snapshot.listenerCount = 8
        snapshot.statuses = ["mainVolume.read": -50, "42.name": 0, "43.name": -1]
        let data = try JSONEncoder().encode(AudioDiagnostic(snapshot))
        let text = String(decoding: data, as: UTF8.self)
        assert(!text.contains("PRIVATE_AUDIO_NAME") && !text.contains("devices") && !text.contains("defaultID"))
        let object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        assert(Set(object.keys) == ["outputCount", "listenerCount", "volume", "muted", "bluetooth", "volumeWritable", "muteWritable", "outputSwitchWritable", "statuses"])
        assert(object["outputCount"] as? Int == 1 && object["listenerCount"] as? Int == 8)
        assert(object["bluetooth"] as? Bool == true && object["volume"] as? Double == 0.5)
        let statuses = object["statuses"] as! [String: [Int]]
        assert(statuses["name"] == [-1, 0] && statuses["mainVolume.read"] == [-50], "Grouping must not discard failures")
        let unknown = try JSONSerialization.jsonObject(with: JSONEncoder().encode(AudioDiagnostic(AudioSnapshot()))) as! [String: Any]
        assert(unknown["volume"] == nil && unknown["muted"] == nil && unknown["bluetooth"] == nil, "Unknown must not become false/zero")
        print("PASS: diagnostic audio whitelist, no device names/IDs, capabilities/status retained, unknown preserved")
    }
}
