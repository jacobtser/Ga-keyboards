import XCTest
@testable import GaCharacters
@testable import GaLayout

final class KeyboardLayoutTests: XCTestCase {
    private var letterKeys: [String] {
        KeyboardLayouts.rows(for: .letters).flatMap { $0.keys.compactMap(\.character) }
    }

    func testEveryGaLetterHasItsOwnKey() {
        XCTAssertEqual(Set(letterKeys), Set(GaCharacters.alphabet))
        XCTAssertEqual(letterKeys.count, GaCharacters.alphabet.count, "no letter appears twice")
    }

    func testThirdRowKeepsTheQwertyShapeWithGaLetters() {
        let rowThree = KeyboardLayouts.rows(for: .letters)[2].keys.compactMap(\.character)
        XCTAssertEqual(rowThree, ["z", "ŋ", "ɔ", "v", "b", "n", "m"])
    }

    func testNonGaLettersAndEveryDigraphAreReachableByLongPress() {
        let strips = Set(letterKeys.flatMap { GaCharacters.popupVariants(for: $0, uppercase: false) })
        for text in ["c", "q", "x"] + GaCharacters.allDigraphs {
            XCTAssertTrue(strips.contains(text), text)
        }
    }

    func testCediSignIsOnTheFirstSymbolPage() {
        let symbols = KeyboardLayouts.rows(for: .symbols).flatMap { $0.keys.compactMap(\.character) }
        XCTAssertTrue(symbols.contains("₵"))
    }

    func testHidingTheGlobeWidensTheSpaceBar() {
        let withGlobe = KeyboardLayouts.rows(for: .letters, showsGlobe: true).last!.keys
        let withoutGlobe = KeyboardLayouts.rows(for: .letters, showsGlobe: false).last!.keys
        XCTAssertFalse(withoutGlobe.contains { $0.action == .globe })
        let space = { (keys: [KeyDefinition]) in keys.first { $0.action == .space }!.weight }
        let globe = withGlobe.first { $0.action == .globe }!.weight
        XCTAssertEqual(space(withoutGlobe), space(withGlobe) + globe, accuracy: 0.0001)
    }

    func testEveryRowFillsTheKeyboardWidth() {
        for page in [KeyboardPage.letters, .symbols, .moreSymbols] {
            for globe in [true, false] {
                for pad in [true, false] {
                    for field in [FieldKind.text, .email, .url] {
                        for row in KeyboardLayouts.rows(for: page, showsGlobe: globe, isPad: pad, field: field) {
                            let width = row.keys.reduce(0) { $0 + $1.weight } + row.inset * 2
                            XCTAssertEqual(width, 10, accuracy: 0.051, "\(page) globe:\(globe) pad:\(pad) \(field)")
                        }
                    }
                }
            }
        }
    }
}
