import Combine
import Foundation

// Only information that changes the overview's structure/text belongs here.
// Audio stays in the Volume subtree, not in the scroll/material container's inputs.
@MainActor final class PanelOverviewState: ObservableObject {
    @Published private(set) var battery = BatterySnapshot()
    @Published private(set) var network = NetworkSnapshot()
    @Published private(set) var height: CGFloat = 380
    @Published private(set) var settingsMessage: String?

    func update(battery value: BatterySnapshot) { if battery != value { battery = value } }
    func update(network value: NetworkSnapshot) { if network != value { network = value } }
    func update(height value: CGFloat) { if height != value { height = value } }
    func update(settingsMessage value: String?) { if settingsMessage != value { settingsMessage = value } }
}
