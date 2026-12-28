import Foundation
import CoreGraphics

struct PopoverGeometry: Codable, Sendable {
    let buttonBounds: CGRect
    let buttonScreenFrame: CGRect
    let buttonIsFlipped: Bool
    let positioningRect: CGRect
    let popoverScreenFrame: CGRect?
    let screenFrame: CGRect
    let screenVisibleFrame: CGRect
    let backingScale: Double
    var contentSize: CGSize? = nil
    var hostingBounds: CGRect? = nil
    var hostingScreenFrame: CGRect? = nil
}

// Development-only observations. No key contents, mouse locations or other apps' identities.
struct PopoverObservation: Codable, Sendable {
    let event: String
    let uptime: TimeInterval
    let shown: Bool
    let windowVisible: Bool
    let windowKey: Bool
    let appActive: Bool
    let menuTracking: Bool
    let settingsVisible: Bool
    let aboutVisible: Bool
    var geometry: PopoverGeometry? = nil
    var mouseMonitorCount: Int = 0
    var scopedPanelObserverCount: Int = 0
}

struct PopoverEvidence: Codable, Sendable {
    private(set) var observations: [PopoverObservation] = []
    mutating func append(_ observation: PopoverObservation) {
        observations.append(observation)
        if observations.count > 32 { observations.removeFirst(observations.count - 32) }
    }
}
