import CoreGraphics

enum KeyboardPage: Equatable {
    case letters
    case symbols
    case moreSymbols
}

enum KeyAction: Equatable {
    case character(String)
    case shift
    case delete
    case space
    case returnKey
    case globe
    case dismiss
    case page(KeyboardPage)
}

struct KeyDefinition: Equatable {
    let action: KeyAction
    var label: String? = nil
    var symbolName: String? = nil
    var weight: CGFloat = 1

    var character: String? {
        if case let .character(value) = action { return value }
        return nil
    }

    /// Letter-style keys are light; everything else uses the darker function colour.
    var isLetterStyle: Bool {
        switch action {
        case .character, .space: return true
        default: return false
        }
    }
}

struct KeyRowDefinition {
    let keys: [KeyDefinition]
    /// Empty space on each side, in key widths (row two is inset by half a key).
    var inset: CGFloat = 0
}

/// What kind of text field the keyboard is typing into.
enum FieldKind {
    case text
    case email
    case url
}

/// The Gã alphabet on a QWERTY footprint. c, q and x are not Gã letters, so
/// ɛ, ŋ and ɔ take the q, x and c keys; v keeps its own key. c, q and x are
/// still in the long-press strips of the keys that replaced them.
enum KeyboardLayouts {

    static func rows(
        for page: KeyboardPage,
        showsGlobe: Bool = true,
        isPad: Bool = false,
        field: FieldKind = .text
    ) -> [KeyRowDefinition] {
        let bottom = bottomRow(page: page, showsGlobe: showsGlobe, isPad: isPad, field: field)
        switch page {
        case .letters:
            let first: [KeyDefinition] = characters(["ɛ", "w", "e", "r", "t", "y", "u", "i", "o", "p"])
            let second: [KeyDefinition] = characters(["a", "s", "d", "f", "g", "h", "j", "k", "l"])
            var third: [KeyDefinition] = [KeyDefinition(action: .shift, symbolName: "shift", weight: 1.5)]
            third.append(contentsOf: characters(["z", "ŋ", "ɔ", "v", "b", "n", "m"]))
            third.append(KeyDefinition(action: .delete, symbolName: "delete.left", weight: 1.5))
            return [
                KeyRowDefinition(keys: first),
                KeyRowDefinition(keys: second, inset: 0.5),
                KeyRowDefinition(keys: third),
                bottom
            ]
        case .symbols:
            let first: [KeyDefinition] = characters(["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"])
            let second: [KeyDefinition] = characters(["-", "/", ":", ";", "(", ")", "₵", "&", "@", "\""])
            var third: [KeyDefinition] = [KeyDefinition(action: .page(.moreSymbols), label: "#+=", weight: 1.45)]
            third.append(contentsOf: characters([".", ",", "?", "!", "'"], weight: 1.42))
            third.append(KeyDefinition(action: .delete, symbolName: "delete.left", weight: 1.45))
            return [KeyRowDefinition(keys: first), KeyRowDefinition(keys: second), KeyRowDefinition(keys: third), bottom]
        case .moreSymbols:
            let first: [KeyDefinition] = characters(["[", "]", "{", "}", "#", "%", "^", "*", "+", "="])
            let second: [KeyDefinition] = characters(["_", "\\", "|", "~", "<", ">", "€", "£", "$", "•"])
            var third: [KeyDefinition] = [KeyDefinition(action: .page(.symbols), label: "123", weight: 1.45)]
            third.append(contentsOf: characters([".", ",", "?", "!", "’"], weight: 1.42))
            third.append(KeyDefinition(action: .delete, symbolName: "delete.left", weight: 1.45))
            return [KeyRowDefinition(keys: first), KeyRowDefinition(keys: second), KeyRowDefinition(keys: third), bottom]
        }
    }

    private static func bottomRow(
        page: KeyboardPage,
        showsGlobe: Bool,
        isPad: Bool,
        field: FieldKind
    ) -> KeyRowDefinition {
        var keys: [KeyDefinition] = []
        if page == .letters {
            keys.append(KeyDefinition(action: .page(.symbols), label: "123", weight: 1.25))
        } else {
            keys.append(KeyDefinition(action: .page(.letters), label: "ABC", weight: 1.25))
        }
        if showsGlobe {
            keys.append(KeyDefinition(action: .globe, symbolName: "globe", weight: 1.25))
        }

        var spaceWeight: CGFloat = 10 - 1.25 - 2.5 - (showsGlobe ? 1.25 : 0) - (isPad ? 1.25 : 0)
        var extras: [KeyDefinition] = []
        switch field {
        case .email:
            extras = [character("@"), character(".")]
        case .url:
            extras = [character("/"), character(".")]
        case .text:
            break
        }
        spaceWeight -= CGFloat(extras.count)

        keys.append(KeyDefinition(action: .space, label: "Gã", weight: spaceWeight))
        keys.append(contentsOf: extras)
        keys.append(KeyDefinition(action: .returnKey, label: "return", weight: 2.5))
        if isPad {
            keys.append(KeyDefinition(action: .dismiss, symbolName: "keyboard.chevron.compact.down", weight: 1.25))
        }
        return KeyRowDefinition(keys: keys)
    }

    private static func character(_ value: String) -> KeyDefinition {
        KeyDefinition(action: .character(value))
    }

    private static func characters(_ values: [String], weight: CGFloat = 1) -> [KeyDefinition] {
        values.map { KeyDefinition(action: .character($0), weight: weight) }
    }
}
