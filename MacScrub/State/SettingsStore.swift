import SwiftUI

@MainActor
@Observable
final class SettingsStore {
    private let defaults: UserDefaults

    /// Internal (not private) so tests reference these by symbol: a rename then breaks
    /// compilation instead of silently un-exercising a test fixture.
    enum Keys {
        static let exitKeyModifiers = "exitKeyModifiers"
        static let timeoutDuration = "timeoutDuration"
        static let exitOnLidOpen = "exitOnLidOpen"
        static let appLanguage = "appLanguage"
        static let appleLanguages = "AppleLanguages"
    }

    // Stored properties with `didSet` rather than computed UserDefaults accessors:
    // `@Observable` tracks only stored properties, so a computed accessor persists
    // correctly but is never observed, and the Preferences UI stops re-rendering.
    // A persistence round-trip test passes either way; the observability tests in
    // SettingsStoreTests are what distinguish them.
    var exitKeyModifiers: ModifierKeyFlags {
        didSet {
            if let data = try? JSONEncoder().encode(exitKeyModifiers) {
                defaults.set(data, forKey: Keys.exitKeyModifiers)
            }
        }
    }

    var timeoutDuration: Int {
        didSet { defaults.set(timeoutDuration, forKey: Keys.timeoutDuration) }
    }

    var exitOnLidOpen: Bool {
        didSet { defaults.set(exitOnLidOpen, forKey: Keys.exitOnLidOpen) }
    }

    var appLanguage: AppLanguage {
        didSet {
            defaults.set(appLanguage.rawValue, forKey: Keys.appLanguage)
            applyAppLanguage()
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        // Sanitize at the boundary. This value becomes ModifierKeyDetector.requiredKeys, which
        // is only ever compared against the four selectable flags: a stray CGEventFlags bit
        // makes requiredKeys.isSubset(of: pressed) unsatisfiable and kills hold-to-exit
        // outright, while an empty set makes it trivially true so any modifier starts the exit
        // timer. A stray bit also inflates `count`, which MainWindowView gates deselection on.
        if let data = defaults.data(forKey: Keys.exitKeyModifiers),
           let flags = try? JSONDecoder().decode(ModifierKeyFlags.self, from: data) {
            // Note: isEmpty is checked AFTER intersecting — a value holding only unselectable
            // bits is non-empty going in and must still fall back.
            let selectable = flags.intersection(.selectableFlags)
            self.exitKeyModifiers = selectable.isEmpty ? .defaultFlags : selectable
        } else {
            self.exitKeyModifiers = .defaultFlags
        }

        self.timeoutDuration = defaults.object(forKey: Keys.timeoutDuration) as? Int ?? 120
        self.exitOnLidOpen = defaults.object(forKey: Keys.exitOnLidOpen) as? Bool ?? false
        self.appLanguage = AppLanguage(rawValue: defaults.string(forKey: Keys.appLanguage) ?? "") ?? .system
    }

    /// Applies the selected language by overriding `AppleLanguages`, or clears the
    /// override to follow the system. Takes effect on next launch.
    private func applyAppLanguage() {
        if let code = appLanguage.localeCode {
            defaults.set([code], forKey: Keys.appleLanguages)
        } else {
            defaults.removeObject(forKey: Keys.appleLanguages)
        }
    }
}
