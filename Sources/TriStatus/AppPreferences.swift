import Foundation
import Combine
import CoreFoundation

// Own only app preferences. Never reset an entire defaults domain or system state.
@MainActor final class AppPreferences: ObservableObject {
    private let defaults: UserDefaults
    @Published var language: AppLanguage { didSet { defaults.set(language.rawValue, forKey: "language") } }
    @Published var colorBluetooth: Bool { didSet { defaults.set(colorBluetooth, forKey: "colorBluetooth") } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // Retire only the old application size key; it never affects fixed rendering.
        defaults.removeObject(forKey: "iconSize")
        language = defaults.string(forKey: "language").flatMap(AppLanguage.init(rawValue:)) ?? .system
        if let value = defaults.object(forKey: "colorBluetooth") as? NSNumber, CFGetTypeID(value) == CFBooleanGetTypeID() {
            colorBluetooth = value.boolValue
        } else { colorBluetooth = true }
    }
    func reset() {
        language = .system
        colorBluetooth = true
    }
}
