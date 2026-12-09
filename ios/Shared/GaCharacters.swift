import Foundation

/// The complete Ga character set used by both the app and the keyboard.
///
/// Every vowel has six forms: plain, acute (high tone), grave (low tone),
/// nasal, nasal + acute and nasal + grave. Where Unicode provides a
/// precomposed letter it is used (á, ã, ĩ, ṹ); otherwise the combining mark is
/// appended (ɛ́, ɔ̃́). Diacritics are always stored tilde first, then tone, so
/// the rendered result is correct in every text field.
enum GaCharacters {

    static let vowelBases: [String] = ["i", "e", "ɛ", "a", "ɔ", "o", "u"]

    static let variants: [String: [String]] = [
        "i": [
            "i",
            "\u{00ED}",                    // í
            "\u{00EC}",                    // ì
            "\u{0129}",                    // ĩ
            "\u{0129}\u{0301}",            // ĩ́
            "\u{0129}\u{0300}"             // ĩ̀
        ],
        "e": [
            "e",
            "\u{00E9}",                    // é
            "\u{00E8}",                    // è
            "\u{1EBD}",                    // ẽ
            "\u{1EBD}\u{0301}",            // ẽ́
            "\u{1EBD}\u{0300}"             // ẽ̀
        ],
        "ɛ": [
            "\u{025B}",                    // ɛ
            "\u{025B}\u{0301}",            // ɛ́
            "\u{025B}\u{0300}",            // ɛ̀
            "\u{025B}\u{0303}",            // ɛ̃
            "\u{025B}\u{0303}\u{0301}",    // ɛ̃́
            "\u{025B}\u{0303}\u{0300}"     // ɛ̃̀
        ],
        "a": [
            "a",
            "\u{00E1}",                    // á
            "\u{00E0}",                    // à
            "\u{00E3}",                    // ã
            "\u{00E3}\u{0301}",            // ã́
            "\u{00E3}\u{0300}"             // ã̀
        ],
        "ɔ": [
            "\u{0254}",                    // ɔ
            "\u{0254}\u{0301}",            // ɔ́
            "\u{0254}\u{0300}",            // ɔ̀
            "\u{0254}\u{0303}",            // ɔ̃
            "\u{0254}\u{0303}\u{0301}",    // ɔ̃́
            "\u{0254}\u{0303}\u{0300}"     // ɔ̃̀
        ],
        "o": [
            "o",
            "\u{00F3}",                    // ó
            "\u{00F2}",                    // ò
            "\u{00F5}",                    // õ
            "\u{00F5}\u{0301}",            // ṍ
            "\u{00F5}\u{0300}"             // õ̀
        ],
        "u": [
            "u",
            "\u{00FA}",                    // ú
            "\u{00F9}",                    // ù
            "\u{0169}",                    // ũ
            "\u{1E79}",                    // ṹ
            "\u{0169}\u{0300}"             // ũ̀
        ]
    ]

    private static let upperBases: [Character: Character] = [
        "i": "I",
        "e": "E",
        "ɛ": "Ɛ",
        "a": "A",
        "ɔ": "Ɔ",
        "o": "O",
        "u": "U",
        "ŋ": "Ŋ"
    ]

    static func isVowel(_ character: String) -> Bool {
        variants[character] != nil
    }

    static func variants(for base: String, uppercase: Bool) -> [String] {
        guard let forms = variants[base] else { return [base] }
        return uppercase ? forms.map { self.uppercase($0) } : forms
    }

    static func lowercaseVariants(for base: String) -> [String] {
        variants[base] ?? [base]
    }

    /// Uppercases a Ga letter without disturbing combining marks. Foundation's
    /// locale-aware uppercase is deliberately avoided so the result is stable
    /// on every device and keyboard language.
    /// ɛ, ŋ and ɔ sit where q, x and v are on QWERTY, so those Latin letters
    /// are offered at the end of the long-press strip on the key that replaced
    /// them. This keeps email addresses, URLs and loanwords typeable.
    private static let latinFallbacks: [String: String] = ["ɛ": "q", "ŋ": "x", "ɔ": "v"]

    /// True when holding the key opens a strip of alternatives.
    static func hasPopup(_ character: String) -> Bool {
        isVowel(character) || latinFallbacks[character] != nil
    }

    /// Everything shown in the long-press strip: vowel forms, then any Latin fallback.
    static func popupVariants(for base: String, uppercase isUpper: Bool) -> [String] {
        var forms = isVowel(base) ? variants(for: base, uppercase: isUpper) : [isUpper ? uppercase(base) : base]
        if let fallback = latinFallbacks[base] {
            forms.append(isUpper ? uppercase(fallback) : fallback)
        }
        return forms
    }

    static func uppercase(_ text: String) -> String {
        guard let first = text.first else { return text }
        let upper = upperBases[first] ?? first.uppercased().first ?? first
        return String(upper) + String(text.dropFirst())
    }

    /// Every vowel and its six written forms, in keyboard order.
    static var groupedForms: [(base: String, forms: [String])] {
        vowelBases.map { ($0, lowercaseVariants(for: $0)) }
    }
}
