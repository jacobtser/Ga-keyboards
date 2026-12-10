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

    /// c, q and x are not part of the Ga alphabet, so ɛ, ŋ and ɔ take their
    /// QWERTY keys (q, x and c). Each Latin letter is the last option in the
    /// long-press strip of the key that replaced it, so email addresses, URLs
    /// and loanwords stay typeable. v is a Ga letter and keeps its own key.
    private static let latinFallbacks: [String: String] = ["ɛ": "q", "ŋ": "x", "ɔ": "c"]

    /// Ga digraphs and trigraphs, offered in the long-press strip of their
    /// first letter.
    static let digraphs: [String: [String]] = [
        "g": ["gb", "gw"],
        "h": ["hw"],
        "j": ["jw"],
        "k": ["kp", "kw"],
        "n": ["ny"],
        "ŋ": ["ŋm", "ŋw"],
        "s": ["sh", "shw"],
        "t": ["ts", "tsw"]
    ]

    /// The 26 letters of the Ga alphabet, in alphabetical order.
    static let alphabet: [String] = [
        "a", "b", "d", "e", "ɛ", "f", "g", "h", "i", "j", "k", "l", "m",
        "n", "ŋ", "o", "ɔ", "p", "r", "s", "t", "u", "v", "w", "y", "z"
    ]

    /// Digraphs and trigraphs in alphabetical order, for the reference card.
    static var allDigraphs: [String] {
        alphabet.flatMap { digraphs[$0] ?? [] }
    }

    /// True when holding the key opens a strip of alternatives.
    static func hasPopup(_ character: String) -> Bool {
        isVowel(character) || latinFallbacks[character] != nil || digraphs[character] != nil
    }

    /// True for keys whose strip offers tone and nasal forms.
    static func hasIntonations(_ character: String) -> Bool {
        isVowel(character)
    }

    /// Everything shown in the long-press strip: vowel forms (or the letter
    /// itself), then Ga digraphs, then any Latin fallback. With shift on,
    /// digraphs are title case (Gb); with caps lock they are all caps (GB).
    static func popupVariants(for base: String, uppercase isUpper: Bool, allCaps: Bool = false) -> [String] {
        let caps = isUpper || allCaps
        let forms = isVowel(base) ? variants(for: base, uppercase: caps) : [caps ? uppercase(base) : base]
        let clusters = (digraphs[base] ?? []).map { cluster -> String in
            if allCaps { return uppercaseAll(cluster) }
            return isUpper ? uppercase(cluster) : cluster
        }
        let fallback = latinFallbacks[base].map { caps ? uppercase($0) : $0 }
        return forms + clusters + (fallback.map { [$0] } ?? [])
    }

    /// Uppercases every letter, keeping combining marks in place.
    static func uppercaseAll(_ text: String) -> String {
        text.map { uppercase(String($0)) }.joined()
    }

    /// Uppercases a Ga letter without disturbing combining marks. Foundation's
    /// locale-aware uppercase is deliberately avoided so the result is stable
    /// on every device and keyboard language.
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
