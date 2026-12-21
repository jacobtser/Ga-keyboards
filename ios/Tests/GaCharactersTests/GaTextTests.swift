import XCTest
@testable import GaCharacters

final class GaTextTests: XCTestCase {

    func testEveryFormIsOneNFCCharacter() {
        for (base, forms) in GaCharacters.groupedForms {
            XCTAssertEqual(Set(forms).count, 6, base)
            for form in forms {
                XCTAssertEqual(form, form.precomposedStringWithCanonicalMapping, form)
                XCTAssertEqual(form.count, 1, form)
            }
        }
        XCTAssertEqual(GaCharacters.variants(for: "o", uppercase: false)[4], "\u{1E4D}")
        XCTAssertEqual(GaCharacters.variants(for: "u", uppercase: false)[4], "\u{1E79}")
        XCTAssertEqual(GaCharacters.variants(for: "ɛ", uppercase: false)[5], "\u{025B}\u{0303}\u{0300}")
    }

    func testTrailingVowel() {
        XCTAssertNil(GaText.trailingVowel(in: ""))
        XCTAssertNil(GaText.trailingVowel(in: "mi b"))
        let found = GaText.trailingVowel(in: "Nyɛ̃́")
        XCTAssertEqual(found?.base, "ɛ")
        XCTAssertEqual(found?.formIndex, 4)
        XCTAssertEqual(found?.isUppercase, false)
        XCTAssertEqual(GaText.trailingVowel(in: "\u{0254}\u{0303}\u{0300}")?.formIndex, 5, "decomposed input")
        XCTAssertEqual(GaText.trailingVowel(in: "o\u{0303}\u{0301}")?.formIndex, 4, "decomposed ṍ")
        XCTAssertEqual(GaText.trailingVowel(in: "Ɔ")?.isUppercase, true)
    }

    func testWordDeletion() {
        XCTAssertEqual(GaText.wordDeletionCount(before: "Mi yɛ́ "), 3)
        XCTAssertEqual(GaText.wordDeletionCount(before: "ŋmɛ̃́"), 3)
        XCTAssertEqual(GaText.wordDeletionCount(before: "hello."), 1)
        XCTAssertEqual(GaText.wordDeletionCount(before: ""), 1)
    }

    func testCapitalisation() {
        XCTAssertTrue(GaText.shouldCapitalize(before: "", mode: .sentences))
        XCTAssertTrue(GaText.shouldCapitalize(before: "Mi yɛ. ", mode: .sentences))
        XCTAssertFalse(GaText.shouldCapitalize(before: "Mi yɛ ", mode: .sentences))
        XCTAssertFalse(GaText.shouldCapitalize(before: "Mi yɛ.", mode: .sentences))
        XCTAssertTrue(GaText.shouldCapitalize(before: "Ofainɛ!\" ", mode: .sentences))
        XCTAssertTrue(GaText.shouldCapitalize(before: "line\n", mode: .sentences))
        XCTAssertTrue(GaText.shouldCapitalize(before: "Ataa ", mode: .words))
        XCTAssertFalse(GaText.shouldCapitalize(before: "", mode: .none))
    }

    func testDoubleSpacePeriod() {
        XCTAssertTrue(GaText.canInsertDoubleSpacePeriod(before: "Mi yɛ́ "))
        XCTAssertFalse(GaText.canInsertDoubleSpacePeriod(before: "Mi yɛ.  "))
        XCTAssertFalse(GaText.canInsertDoubleSpacePeriod(before: " "))
        XCTAssertFalse(GaText.canInsertDoubleSpacePeriod(before: "What? "))
    }
}
