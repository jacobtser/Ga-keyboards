import UIKit

/// Colours for the "Kente" visual design: warm sand / charcoal surfaces, deep
/// kente green (light) or kente gold (dark) as the accent, and a gold marker
/// under every vowel that has an intonation strip, and a woven kente band
/// along the top edge. Values match the Android
/// `KeyboardThemes` so both keyboards look the same.
struct KeyboardPalette {
    let isDark: Bool
    let background: UIColor
    let keyBackground: UIColor
    let specialKeyBackground: UIColor
    let keyPressed: UIColor
    let specialKeyPressed: UIColor
    let keyShadow: UIColor
    let accent: UIColor
    let accentSelected: UIColor
    let onAccent: UIColor
    let accentHint: UIColor
    let keyText: UIColor
    let secondaryText: UIColor
    let popupBackground: UIColor
    let popupBorder: UIColor
    let popupShadow: UIColor
    let noticeBackground: UIColor
}

private func rgb(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat, _ alpha: CGFloat = 1) -> UIColor {
    UIColor(red: red / 255, green: green / 255, blue: blue / 255, alpha: alpha)
}

enum KeyboardThemes {

    static let dark = KeyboardPalette(
        isDark: true,
        background: rgb(20, 21, 18),
        keyBackground: rgb(48, 49, 44),
        specialKeyBackground: rgb(34, 35, 31),
        keyPressed: rgb(74, 75, 67),
        specialKeyPressed: rgb(60, 61, 54),
        keyShadow: rgb(0, 0, 0, 0.78),
        accent: rgb(242, 177, 60),
        accentSelected: rgb(255, 205, 110),
        onAccent: rgb(36, 24, 0),
        accentHint: rgb(242, 177, 60),
        keyText: rgb(245, 242, 234),
        secondaryText: rgb(189, 183, 169),
        popupBackground: rgb(58, 59, 53),
        popupBorder: rgb(86, 87, 78),
        popupShadow: rgb(0, 0, 0, 0.55),
        noticeBackground: rgb(58, 59, 53, 0.97)
    )

    static let light = KeyboardPalette(
        isDark: false,
        background: rgb(232, 227, 217),
        keyBackground: rgb(255, 253, 248),
        specialKeyBackground: rgb(207, 198, 182),
        keyPressed: rgb(236, 229, 216),
        specialKeyPressed: rgb(185, 174, 155),
        keyShadow: rgb(120, 108, 88, 0.43),
        accent: rgb(15, 107, 79),
        accentSelected: rgb(19, 138, 102),
        onAccent: .white,
        accentHint: rgb(201, 140, 18),
        keyText: rgb(27, 26, 23),
        secondaryText: rgb(94, 87, 75),
        popupBackground: rgb(255, 253, 248),
        popupBorder: rgb(196, 187, 170),
        popupShadow: rgb(80, 66, 40, 0.28),
        noticeBackground: rgb(27, 26, 23, 0.94)
    )

    static func palette(
        mode: KeyboardThemeMode,
        traitCollection: UITraitCollection
    ) -> KeyboardPalette {
        let useDark: Bool
        switch mode {
        case .dark:
            useDark = true
        case .light:
            useDark = false
        case .system:
            useDark = traitCollection.userInterfaceStyle == .dark
        }
        return useDark ? dark : light
    }
}
