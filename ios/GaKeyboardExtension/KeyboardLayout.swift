import CoreGraphics

enum KeyAction: Equatable {
    case character
    case shift
    case delete
    case space
    case returnKey
    case globe
    case mic
    case toSymbols
    case toMoreSymbols
    case toLetters
}

struct KeyDefinition: Equatable {
    let action: KeyAction
    var character: String? = nil
    var label: String? = nil
    var weight: CGFloat = 1
    var symbolName: String? = nil
}

struct KeyRowDefinition {
    let keys: [KeyDefinition]
    var inset: CGFloat = 0
}

enum KeyboardPage {
    case letters
    case symbols
    case moreSymbols
}

/// The layout follows the supplied Ga mock-up: the Ga alphabet is mapped onto
/// a familiar QWERTY footprint, with ɛ, ŋ and ɔ taking the unused q, x and v
/// positions.
enum KeyboardLayouts {

    static func rows(for page: KeyboardPage) -> [KeyRowDefinition] {
        switch page {
        case .letters: return letterRows()
        case .symbols: return symbolRows()
        case .moreSymbols: return moreSymbolRows()
        }
    }

    private static func letterRows() -> [KeyRowDefinition] {
        let rowOne = KeyRowDefinition(keys: [
            character("ɛ"), character("w"), character("e"), character("r"),
            character("t"), character("y"), character("u"), character("i"),
            character("o"), character("p")
        ])

        let rowTwo = KeyRowDefinition(
            keys: [
                character("a"), character("s"), character("d"), character("f"),
                character("g"), character("h"), character("j"), character("k"),
                character("l")
            ],
            inset: 0.5
        )

        let rowThree = KeyRowDefinition(
            keys: [
                KeyDefinition(action: .shift, symbolName: "shift.fill"),
                character("z"),
                character("ŋ"),
                character("c"),
                character("ɔ"),
                character("b"),
                character("n"),
                character("m"),
                KeyDefinition(action: .delete, symbolName: "delete.left")
            ],
            inset: 0.5
        )

        return [rowOne, rowTwo, rowThree, utilityRow(toLetters: false)]
    }

    private static func symbolRows() -> [KeyRowDefinition] {
        [
            KeyRowDefinition(keys: "1234567890".map { character(String($0)) }),
            KeyRowDefinition(
                keys: ["-", "/", ":", ";", "(", ")", "₵", "&", "@", "\""]
                    .map(character)
            ),
            KeyRowDefinition(keys: [
                KeyDefinition(action: .toMoreSymbols, label: "#+=", weight: 1.5),
                character("."),
                character(","),
                character("?"),
                character("!"),
                character("'"),
                character("\""),
                character("~"),
                KeyDefinition(
                    action: .delete,
                    weight: 1.5,
                    symbolName: "delete.left"
                )
            ]),
            utilityRow(toLetters: true)
        ]
    }

    private static func moreSymbolRows() -> [KeyRowDefinition] {
        [
            KeyRowDefinition(keys: ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="]
                .map(character)),
            KeyRowDefinition(keys: ["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•"]
                .map(character)),
            KeyRowDefinition(keys: [
                KeyDefinition(action: .toSymbols, label: "123", weight: 1.5),
                character("“"),
                character("”"),
                character("‘"),
                character("’"),
                character("…"),
                character("—"),
                character("·"),
                KeyDefinition(
                    action: .delete,
                    weight: 1.5,
                    symbolName: "delete.left"
                )
            ]),
            utilityRow(toLetters: true)
        ]
    }

    private static func utilityRow(toLetters: Bool) -> KeyRowDefinition {
        KeyRowDefinition(keys: [
            KeyDefinition(
                action: toLetters ? .toLetters : .toSymbols,
                label: toLetters ? "ABC" : "123",
                weight: 1.3
            ),
            KeyDefinition(action: .globe, symbolName: "globe"),
            KeyDefinition(action: .mic, symbolName: "mic.fill"),
            KeyDefinition(action: .space, label: "space", weight: 4.7),
            KeyDefinition(action: .returnKey, label: "return", weight: 2)
        ])
    }

    private static func character(_ value: String) -> KeyDefinition {
        KeyDefinition(action: .character, character: value)
    }
}
