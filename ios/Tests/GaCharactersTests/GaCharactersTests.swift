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

    func testReplacedQwertyLettersAreInTheLongPressStrip() {
        XCTAssertEqual(GaCharacters.popupVariants(for: "ɛ", uppercase: false).last, "q")
        XCTAssertEqual(GaCharacters.popupVariants(for: "ɔ", uppercase: true).last, "V")
        XCTAssertEqual(GaCharacters.popupVariants(for: "ŋ", uppercase: false), ["ŋ", "x"])
        XCTAssertEqual(GaCharacters.popupVariants(for: "ŋ", uppercase: true), ["Ŋ", "X"])
        XCTAssertEqual(GaCharacters.popupVariants(for: "a", uppercase: false), GaCharacters.variants(for: "a", uppercase: false))
        XCTAssertTrue(GaCharacters.hasPopup("ŋ"))
        XCTAssertFalse(GaCharacters.hasPopup("z"))
    }
}
