import Foundation

/// Text rules used by the keyboard. Kept free of UIKit so they can be tested
/// on any machine with a Swift compiler (see `ios/Tests`).
enum GaText {

    /// A Gã vowel at the very end of the text before the cursor.
    struct TrailingVowel: Equatable {
        /// Lowercase base letter, for example "ɛ".
        let base: String
        /// Whether the vowel was typed as a capital.
        let isUppercase: Bool
        /// Which of the six forms it is (0 = plain … 5 = nasal + low).
        let formIndex: Int
        /// The exact text of the vowel as it appears in the document.
        let text: String
    }

    private struct FormKey { let base: String; let upper: Bool; let index: Int }

    private static let formLookup: [String: FormKey] = {
        var table: [String: FormKey] = [:]
        for base in GaCharacters.vowelBases {
            for upper in [false, true] {
                for (index, form) in GaCharacters.variants(for: base, uppercase: upper).enumerated() {
                    table[form.precomposedStringWithCanonicalMapping] = FormKey(base: base, upper: upper, index: index)
                }
            }
        }
        return table
    }()

    /// Returns the Gã vowel that ends `text`, in any of its forms, or `nil`.
    static func trailingVowel(in text: String) -> TrailingVowel? {
        guard let last = text.last else { return nil }
        let normalized = String(last).precomposedStringWithCanonicalMapping
        guard let key = formLookup[normalized] else { return nil }
        return TrailingVowel(base: key.base, isUppercase: key.upper, formIndex: key.index, text: String(last))
    }

    /// The number of characters (grapheme clusters) that a word-delete should
    /// remove: trailing spaces first, then the word itself, or a single
    /// punctuation mark.
    static func wordDeletionCount(before text: String) -> Int {
        var count = 0
        var characters = Array(text)
        while let last = characters.last, last == " " || last == "\t" {
            characters.removeLast(); count += 1
        }
        if let last = characters.last, last == "\n" { return max(count, 1) }
        guard let last = characters.last else { return max(count, 1) }
        if isWordCharacter(last) {
            while let current = characters.last, isWordCharacter(current) {
                characters.removeLast(); count += 1
            }
        } else {
            count += 1
        }
        return max(count, 1)
    }

    static func isWordCharacter(_ character: Character) -> Bool {
        character.isLetter || character.isNumber || character == "'" || character == "’"
            || character.unicodeScalars.allSatisfy { $0.properties.generalCategory == .nonspacingMark }
    }

    enum CapitalizationMode { case none, words, sentences, allCharacters }

    /// Whether the next letter should start in uppercase.
    static func shouldCapitalize(before text: String, mode: CapitalizationMode) -> Bool {
        switch mode {
        case .none:
            return false
        case .allCharacters:
            return true
        case .words:
            guard let last = text.last else { return true }
            return last.isWhitespace || last.isNewline
        case .sentences:
            let trimmed = text.replacingOccurrences(of: "[ \\t]+$", with: "", options: .regularExpression)
            if trimmed.isEmpty { return true }
            if text.hasSuffix("\n") { return true }
            guard text.last?.isWhitespace == true else { return false }
            let closing: Set<Character> = ["\"", "'", ")", "]", "”", "’", "»"]
            var scan = Array(trimmed)
            while let last = scan.last, closing.contains(last) { scan.removeLast() }
            guard let mark = scan.last else { return true }
            return mark == "." || mark == "!" || mark == "?" || mark == "…"
        }
    }

    /// Whether a second quick space should become ". ": the text has to end
    /// with one space that follows a letter, number or closing mark.
    static func canInsertDoubleSpacePeriod(before text: String) -> Bool {
        guard text.hasSuffix(" "), !text.hasSuffix("  ") else { return false }
        let withoutSpace = text.dropLast()
        guard let previous = withoutSpace.last else { return false }
        return isWordCharacter(previous) || previous == ")" || previous == "\"" || previous == "”"
    }
}
