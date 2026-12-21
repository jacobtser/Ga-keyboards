import Foundation

/// Look and feel choices for the keyboard.
enum KeyboardThemeMode: Int, CaseIterable {
    case system = 0
    case light = 1
    case dark = 2
    case kente = 3

    var title: String {
        switch self {
        case .system: return "Auto"
        case .light: return "Light"
        case .dark: return "Dark"
        case .kente: return "Kente"
        }
    }
}

/// Settings live in the keyboard's own storage, so they work without Full
/// Access and without an App Group (which free Apple ID signing and
/// sideloading tools often can't provide). Nothing typed is ever stored.
final class KeyboardSettings {

    static let shared = KeyboardSettings()

    private let defaults = UserDefaults.standard

    private enum Key {
        static let theme = "ga.theme"
        static let keyClicks = "ga.keyClicks"
        static let haptics = "ga.haptics"
        static let autoCapitals = "ga.autoCapitals"
        static let doubleSpacePeriod = "ga.doubleSpacePeriod"
    }

    private init() {
        defaults.register(defaults: [
            Key.theme: KeyboardThemeMode.system.rawValue,
            Key.keyClicks: true,
            Key.haptics: true,
            Key.autoCapitals: true,
            Key.doubleSpacePeriod: true
        ])
    }

    var theme: KeyboardThemeMode {
        get { KeyboardThemeMode(rawValue: defaults.integer(forKey: Key.theme)) ?? .system }
        set { defaults.set(newValue.rawValue, forKey: Key.theme) }
    }

    var keyClicks: Bool {
        get { defaults.bool(forKey: Key.keyClicks) }
        set { defaults.set(newValue, forKey: Key.keyClicks) }
    }

    var haptics: Bool {
        get { defaults.bool(forKey: Key.haptics) }
        set { defaults.set(newValue, forKey: Key.haptics) }
    }

    var autoCapitals: Bool {
        get { defaults.bool(forKey: Key.autoCapitals) }
        set { defaults.set(newValue, forKey: Key.autoCapitals) }
    }

    var doubleSpacePeriod: Bool {
        get { defaults.bool(forKey: Key.doubleSpacePeriod) }
        set { defaults.set(newValue, forKey: Key.doubleSpacePeriod) }
    }
}
