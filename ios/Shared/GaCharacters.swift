import Foundation

/// The complete Gã character set used by both the app and the keyboard.
///
/// Every vowel has six written forms: plain, high tone (acute), low tone
/// (grave), nasal, nasal + high and nasal + low. Every form is stored in
/// Unicode NFC, so a precomposed letter is used wherever Unicode has one
/// (á, ã, ĩ, ṍ, ṹ) and combining marks follow the base letter otherwise
/// (ɛ́, ɔ̃́). The tilde always comes before the tone mark.
enum GaCharacters {

    /// Vowels in keyboard and chart order.
    static let vowelBases: [String] = ["a", "e", "ɛ", "i", "o", "ɔ", "u"]

    /// Names of the six forms, in strip order. Used for VoiceOver and the chart.
    static let formNames: [String] = [
        "plain", "high tone", "low tone", "nasal", "nasal, high tone", "nasal, low tone"
    ]

    /// Short column titles for the chart in the app.
    static let formShortNames: [String] = ["Plain", "High", "Low", "Nasal", "Nasal high", "Nasal low"]

    private static let acute = "\u{0301}"
    private static let grave = "\u{0300}"
    private static let tilde = "\u{0303}"

    /// The six forms of a lowercase vowel, built from its base letter.
    private static func forms(of base: String) -> [String] {
        [
            base,
            base + acute,
            base + grave,
            base + tilde,
            base + tilde + acute,
            base + tilde + grave
        ].map { $0.precomposedStringWithCanonicalMapping }
    }

    static let variants: [String: [String]] = {
        var table: [String: [String]] = [:]
        for base in vowelBases { table[base] = forms(of: base) }
        return table
    }()

    private static let upperBases: [Character: Character] = [
        "a": "A", "e": "E", "ɛ": "Ɛ", "i": "I", "o": "O", "ɔ": "Ɔ", "u": "U", "ŋ": "Ŋ"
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

    /// c, q and x are not part of the Gã alphabet, so ɛ, ŋ and ɔ take their
    /// QWERTY keys (q, x and c). Each Latin letter is the last option in the
    /// long-press strip of the key that replaced it, so email addresses, URLs
    /// and loanwords stay typeable. v is a Gã letter and keeps its own key.
    private static let latinFallbacks: [String: String] = ["ɛ": "q", "ŋ": "x", "ɔ": "c"]

    /// Gã digraphs and trigraphs, offered in the long-press strip of their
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

    /// The 26 letters of the Gã alphabet, in alphabetical order.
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
    /// itself), then Gã digraphs, then any Latin fallback. With shift on,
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

    /// Uppercases a Gã letter without disturbing its marks. Foundation's
    /// locale-aware uppercasing is avoided on purpose so the result is the
    /// same on every device and in every keyboard language.
    static func uppercase(_ text: String) -> String {
        let decomposed = text.decomposedStringWithCanonicalMapping
        guard let firstScalar = decomposed.unicodeScalars.first else { return text }
        let base = Character(firstScalar)
        let simple = String(base).uppercased()
        let upper = upperBases[base] ?? (simple.count == 1 ? Character(simple) : base)
        let rest = String(decomposed.unicodeScalars.dropFirst())
        return (String(upper) + rest).precomposedStringWithCanonicalMapping
    }

    /// Every vowel and its six forms, in chart order.
    static var groupedForms: [(base: String, forms: [String])] {
        vowelBases.map { ($0, lowercaseVariants(for: $0)) }
    }
}
