import UIKit

/// Colours for one keyboard theme.
struct KeyboardPalette {
    /// `.clear` lets the system keyboard backdrop show through (Auto theme).
    let background: UIColor
    let letterKey: UIColor
    let letterKeyPressed: UIColor
    let functionKey: UIColor
    let functionKeyPressed: UIColor
    let keyText: UIColor
    let secondaryText: UIColor
    let keyShadow: UIColor
    let accent: UIColor
    let accentText: UIColor
    let popup: UIColor
    let popupBorder: UIColor
    let isDark: Bool
    let showsKenteStripe: Bool
}

enum KeyboardThemes {

    private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> UIColor {
        UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: a)
    }

    /// Matches the iOS system keyboard in light mode.
    private static func nativeLight(background: UIColor) -> KeyboardPalette {
        KeyboardPalette(
            background: background,
            letterKey: .white,
            letterKeyPressed: rgb(171, 177, 186),
            functionKey: rgb(171, 177, 186),
            functionKeyPressed: .white,
            keyText: .black,
            secondaryText: rgb(84, 90, 99),
            keyShadow: rgb(136, 138, 142),
            accent: rgb(0, 122, 255),
            accentText: .white,
            popup: .white,
            popupBorder: rgb(0, 0, 0, 0.12),
            isDark: false,
            showsKenteStripe: false
        )
    }

    /// Matches the iOS system keyboard in dark mode.
    private static func nativeDark(background: UIColor) -> KeyboardPalette {
        KeyboardPalette(
            background: background,
            letterKey: rgb(107, 107, 107),
            letterKeyPressed: rgb(71, 71, 71),
            functionKey: rgb(71, 71, 71),
            functionKeyPressed: rgb(107, 107, 107),
            keyText: .white,
            secondaryText: rgb(200, 200, 204),
            keyShadow: rgb(0, 0, 0, 0.55),
            accent: rgb(10, 132, 255),
            accentText: .white,
            popup: rgb(107, 107, 107),
            popupBorder: rgb(0, 0, 0, 0.3),
            isDark: true,
            showsKenteStripe: false
        )
    }

    /// Warm black and gold, with a kente stripe under the tone bar.
    static let kente = KeyboardPalette(
        background: rgb(24, 19, 14),
        letterKey: rgb(52, 43, 33),
        letterKeyPressed: rgb(78, 63, 45),
        functionKey: rgb(78, 63, 45),
        functionKeyPressed: rgb(52, 43, 33),
        keyText: rgb(250, 238, 214),
        secondaryText: rgb(216, 190, 146),
        keyShadow: rgb(0, 0, 0, 0.6),
        accent: rgb(238, 174, 41),
        accentText: rgb(31, 22, 10),
        popup: rgb(64, 53, 40),
        popupBorder: rgb(238, 174, 41, 0.35),
        isDark: true,
        showsKenteStripe: true
    )

    static func palette(mode: KeyboardThemeMode, traitCollection: UITraitCollection) -> KeyboardPalette {
        switch mode {
        case .system:
            return traitCollection.userInterfaceStyle == .dark
                ? nativeDark(background: .clear)
                : nativeLight(background: .clear)
        case .light:
            return nativeLight(background: rgb(209, 212, 217))
        case .dark:
            return nativeDark(background: rgb(43, 43, 45))
        case .kente:
            return kente
        }
    }

    /// Colours of the stripe drawn under the tone bar in the Kente theme.
    static let kenteStripe: [UIColor] = [
        rgb(238, 174, 41), rgb(22, 122, 74), rgb(238, 174, 41), rgb(196, 42, 36), rgb(16, 16, 16)
    ]
}
