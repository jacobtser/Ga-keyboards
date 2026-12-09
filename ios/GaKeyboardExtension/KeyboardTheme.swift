import UIKit

struct KeyboardPalette {
    let isDark: Bool
    let background: UIColor
    let keyBackground: UIColor
    let specialKeyBackground: UIColor
    let keyPressed: UIColor
    let specialKeyPressed: UIColor
    let accent: UIColor
    let accentSelected: UIColor
    let keyText: UIColor
    let secondaryText: UIColor
    let noticeBackground: UIColor
}

enum KeyboardThemes {

    static let dark = KeyboardPalette(
        isDark: true,
        background: UIColor(red: 31 / 255, green: 31 / 255, blue: 31 / 255, alpha: 1),
        keyBackground: UIColor(red: 74 / 255, green: 74 / 255, blue: 74 / 255, alpha: 1),
        specialKeyBackground: UIColor(red: 58 / 255, green: 58 / 255, blue: 58 / 255, alpha: 1),
        keyPressed: UIColor(red: 105 / 255, green: 105 / 255, blue: 105 / 255, alpha: 1),
        specialKeyPressed: UIColor(red: 84 / 255, green: 84 / 255, blue: 84 / 255, alpha: 1),
        accent: UIColor(red: 41 / 255, green: 168 / 255, blue: 224 / 255, alpha: 1),
        accentSelected: UIColor(red: 105 / 255, green: 205 / 255, blue: 244 / 255, alpha: 1),
        keyText: UIColor(red: 247 / 255, green: 247 / 255, blue: 247 / 255, alpha: 1),
        secondaryText: UIColor(red: 196 / 255, green: 196 / 255, blue: 196 / 255, alpha: 1),
        noticeBackground: UIColor(red: 44 / 255, green: 44 / 255, blue: 44 / 255, alpha: 0.97)
    )

    static let light = KeyboardPalette(
        isDark: false,
        background: UIColor(red: 213 / 255, green: 218 / 255, blue: 225 / 255, alpha: 1),
        keyBackground: .white,
        specialKeyBackground: UIColor(red: 184 / 255, green: 191 / 255, blue: 201 / 255, alpha: 1),
        keyPressed: UIColor(red: 207 / 255, green: 216 / 255, blue: 226 / 255, alpha: 1),
        specialKeyPressed: UIColor(red: 158 / 255, green: 168 / 255, blue: 181 / 255, alpha: 1),
        accent: UIColor(red: 11 / 255, green: 121 / 255, blue: 174 / 255, alpha: 1),
        accentSelected: UIColor(red: 55 / 255, green: 165 / 255, blue: 214 / 255, alpha: 1),
        keyText: UIColor(red: 17 / 255, green: 18 / 255, blue: 20 / 255, alpha: 1),
        secondaryText: UIColor(red: 71 / 255, green: 78 / 255, blue: 88 / 255, alpha: 1),
        noticeBackground: UIColor(red: 38 / 255, green: 44 / 255, blue: 52 / 255, alpha: 0.96)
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
