import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Sendable {
    case system, simplifiedChinese = "zh-Hans", english = "en"
    func resolved(preferred: [String] = Locale.preferredLanguages) -> String {
        if self != .system { return rawValue }
        let first = (preferred.first ?? "en").lowercased().replacingOccurrences(of: "_", with: "-")
        if first.hasPrefix("zh-hans") || first == "zh" || first == "zh-cn" || first == "zh-sg" { return "zh-Hans" }
        return "en"
    }
}

// Native bundle resources, explicitly chosen per app. No AppleLanguages override/swizzling.
struct AppStrings: Equatable, Sendable {
    let code: String
    let resources: URL
    private let localizedBundle: Bundle?
    init(language: AppLanguage, resources: URL = Bundle.main.resourceURL ?? Bundle.main.bundleURL) {
        code = language.resolved()
        self.resources = resources
        localizedBundle = Bundle(url: resources.appendingPathComponent(code + ".lproj", isDirectory: true))
    }
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.code == rhs.code && lhs.resources == rhs.resources }
    func text(_ key: String) -> String {
        // Keep OSStatus intact while translating the user-facing error wrapper.
        let prefix = "Audio operation failed (OSStatus "
        if key.hasPrefix(prefix), key.hasSuffix(")."), key != "Audio operation failed (OSStatus %@)." {
            return format("Audio operation failed (OSStatus %@).", String(key.dropFirst(prefix.count).dropLast(2)))
        }
        return localizedBundle?.localizedString(forKey: key, value: key, table: "Localizable") ?? key
    }
    func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: Locale(identifier: code), arguments: arguments)
    }
}
private struct AppStringsKey: EnvironmentKey { static let defaultValue = AppStrings(language: .system) }
extension EnvironmentValues {
    var appStrings: AppStrings {
        get { self[AppStringsKey.self] }
        set { self[AppStringsKey.self] = newValue }
    }
}
