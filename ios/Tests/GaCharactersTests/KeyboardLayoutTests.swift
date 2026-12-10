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
        XCTAssertEqual(space(withoutGlobe), space(withGlobe) + 1)
    }
}
