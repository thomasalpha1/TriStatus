import Foundation

enum WiFiPermission: String, Codable, Sendable {
    case notDetermined, denied, restricted, authorized, unavailable
    var canRead: Bool { self == .authorized }
    static func shouldRequest(visible: Bool, wifi: Bool, status: Self, requestPending: Bool) -> Bool {
        visible && wifi && status == .notDetermined && !requestPending
    }
}

// Keep the reusable single-flight/epoch protection; no detail pages or sampling timer.
struct SSIDReadGate {
    private var generation: UInt64 = 0
    private var active = false
    private var flight: UInt64?
    private var expired = false
    var inFlightCount: Int { flight == nil ? 0 : 1 }
    mutating func update(active: Bool) { generation &+= 1; self.active = active }
    mutating func begin() -> UInt64? {
        guard active, flight == nil else { return nil }
        generation &+= 1
        flight = generation; expired = false
        return generation
    }
    mutating func expire(_ ticket: UInt64) -> Bool {
        guard flight == ticket else { return false }
        expired = true
        return active && ticket == generation
    }
    mutating func finish(_ ticket: UInt64) -> Bool {
        guard flight == ticket else { return false }
        let accepted = active && generation == ticket && !expired
        flight = nil; expired = false
        return accepted
    }
}
