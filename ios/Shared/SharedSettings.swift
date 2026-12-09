import Foundation

/// Settings shared between the container app and the keyboard extension.
///
/// The keyboard works without Full Access; in that case the app group
/// container is unavailable and the extension falls back to its own defaults.
/// No typing data is ever written to these defaults.
enum SharedSettings {

    static let appGroupID = "group.com.gakeyboard.app"

    enum Key {
        static let themeMode = "themeMode"
        static let soundEnabled = "soundEnabled"
        static let hapticsEnabled = "hapticsEnabled"
    }

    /// `true` when the App Group container is reachable (requires Full Access
    /// for a third-party keyboard extension).
    static var isSharedContainerAvailable: Bool {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupID
        ) != nil
    }

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static func registerDefaults() {
        defaults.register(defaults: [
            Key.themeMode: KeyboardThemeMode.system.rawValue,
            Key.soundEnabled: true,
            Key.hapticsEnabled: true
        ])
    }
}

enum KeyboardThemeMode: Int, CaseIterable, Identifiable {
    case system = 0
    case dark = 1
    case light = 2

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .dark: return "Dark"
        case .light: return "Light"
        }
    }
}
