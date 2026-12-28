import AppKit

@main struct PreferencesTests {
    @MainActor static func main() {
        let domain = "local.TriStatus.Tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }
        defaults.set(28, forKey: "iconSize")
        let preferences = AppPreferences(defaults: defaults)
        assert(defaults.object(forKey: "iconSize") == nil, "Retired size preference must be removed on load")
        assert(preferences.language == .system && preferences.colorBluetooth)
        preferences.language = .simplifiedChinese; preferences.colorBluetooth = false
        let restored = AppPreferences(defaults: defaults)
        assert(restored.language == .simplifiedChinese && !restored.colorBluetooth)
        for legacy in [20, 28, "broken"] as [Any] {
            defaults.set(legacy, forKey: "iconSize")
            _ = AppPreferences(defaults: defaults)
            assert(defaults.object(forKey: "iconSize") == nil)
        }
        defaults.set("xx", forKey: "language")
        defaults.set("broken", forKey: "colorBluetooth")
        let invalid = AppPreferences(defaults: defaults)
        assert(invalid.language == .system && invalid.colorBluetooth)
        defaults.set("keep", forKey: "unrelated")
        preferences.reset()
        assert(preferences.language == .system && preferences.colorBluetooth)
        assert(defaults.string(forKey: "unrelated") == "keep", "Reset owns only remaining app preferences")
        assert(AppLanguage.system.resolved(preferred: ["zh-Hans-CN", "en"]) == "zh-Hans")
        assert(AppLanguage.system.resolved(preferred: ["zh-TW", "en"]) == "en")
        assert(AppLanguage.system.resolved(preferred: ["fr-FR", "zh-Hans"]) == "en")
        assert(AppLanguage.english.resolved(preferred: ["zh-Hans"]) == "en")
        let en = AppStrings(language: .english, resources: URL(fileURLWithPath: "Resources")), zh = AppStrings(language: .simplifiedChinese, resources: URL(fileURLWithPath: "Resources"))
        assert(en.text("Battery") == "Battery" && zh.text("Battery") == "电池")
        assert(zh.text("Unavailable") == "无法获取")
        assert(zh.text("Audio operation failed (OSStatus -50).").contains("-50"))
        assert(zh.text("Audio operation failed (OSStatus -50).") != en.text("Audio operation failed (OSStatus -50)."))
        assert(StatusIcon.size == NSSize(width: 24, height: 24))
        for height in [20.0, 22, 24, 28, 40] {
            let actual = StatusIcon.displaySize(availableHeight: height)
            assert(actual == min(24, height))
            assert(StatusIcon.itemWidth(displaySize: actual) == actual + 8)
        }
        assert(StatusIcon.displaySize(availableHeight: .nan) == 24)
        assert(StatusIcon.displaySize(availableHeight: 0) == 24)
        print("PASS: retired size migration, two-key persistence/reset, invalid fallback, localization and fixed 24pt height limits")
    }
}
