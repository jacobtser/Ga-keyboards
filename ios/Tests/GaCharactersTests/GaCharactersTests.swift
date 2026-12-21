import XCTest
@testable import GaCharacters

final class GaCharactersTests: XCTestCase {
    func testEveryVowelHasSixForms() {
        for base in GaCharacters.vowelBases {
            XCTAssertEqual(GaCharacters.variants(for: base, uppercase: false).count, 6, base)
        }
    }

    func testUppercaseUsesGaCapitals() {
        XCTAssertEqual(GaCharacters.uppercase("ɛ"), "Ɛ")
        XCTAssertEqual(GaCharacters.uppercase("ɔ"), "Ɔ")
        XCTAssertEqual(GaCharacters.uppercase("ŋ"), "Ŋ")
        XCTAssertEqual(GaCharacters.uppercase("ɛ\u{0303}\u{0301}").unicodeScalars.map(\.value), [0x190, 0x303, 0x301])
    }

    func testNonGaQwertyLettersAreInTheStripOfTheKeyThatReplacedThem() {
        XCTAssertEqual(GaCharacters.popupVariants(for: "ɛ", uppercase: false).last, "q")
        XCTAssertEqual(GaCharacters.popupVariants(for: "ɔ", uppercase: false).last, "c")
        XCTAssertEqual(GaCharacters.popupVariants(for: "ɔ", uppercase: true).last, "C")
        XCTAssertEqual(GaCharacters.popupVariants(for: "ŋ", uppercase: false), ["ŋ", "ŋm", "ŋw", "x"])
        XCTAssertEqual(GaCharacters.popupVariants(for: "a", uppercase: false), GaCharacters.variants(for: "a", uppercase: false))
        XCTAssertTrue(GaCharacters.hasPopup("ŋ"))
        XCTAssertFalse(GaCharacters.hasPopup("z"))
        XCTAssertFalse(GaCharacters.hasPopup("v"), "v is a Ga letter with its own key")
    }

    func testGaDigraphsAndTrigraphsAreOfferedOnTheirFirstLetter() {
        XCTAssertEqual(GaCharacters.popupVariants(for: "g", uppercase: false), ["g", "gb", "gw"])
        XCTAssertEqual(GaCharacters.popupVariants(for: "k", uppercase: false), ["k", "kp", "kw"])
        XCTAssertEqual(GaCharacters.popupVariants(for: "t", uppercase: false), ["t", "ts", "tsw"])
        XCTAssertEqual(GaCharacters.popupVariants(for: "s", uppercase: false), ["s", "sh", "shw"])
        XCTAssertEqual(GaCharacters.popupVariants(for: "n", uppercase: false), ["n", "ny"])
        XCTAssertEqual(
            Set(GaCharacters.allDigraphs),
            ["gb", "gw", "hw", "jw", "kp", "kw", "ny", "ŋm", "ŋw", "sh", "ts", "shw", "tsw"]
        )
    }

    func testDigraphsAreTitleCaseWithShiftAndAllCapsWithCapsLock() {
        XCTAssertEqual(GaCharacters.popupVariants(for: "ŋ", uppercase: true), ["Ŋ", "Ŋm", "Ŋw", "X"])
        XCTAssertEqual(GaCharacters.popupVariants(for: "ŋ", uppercase: true, allCaps: true), ["Ŋ", "ŊM", "ŊW", "X"])
        XCTAssertEqual(GaCharacters.uppercaseAll("tsw"), "TSW")
        XCTAssertEqual(GaCharacters.uppercaseAll("ɛɔ\u{0303}\u{0301}"), "ƐƆ\u{0303}\u{0301}")
    }

    func testAlphabetHasTheTwentySixGaLetters() {
        XCTAssertEqual(GaCharacters.alphabet.count, 26)
        for letter in ["c", "q", "x"] {
            XCTAssertFalse(GaCharacters.alphabet.contains(letter), letter)
        }
        for letter in ["ɛ", "ɔ", "ŋ", "v"] {
            XCTAssertTrue(GaCharacters.alphabet.contains(letter), letter)
        }
    }
}
