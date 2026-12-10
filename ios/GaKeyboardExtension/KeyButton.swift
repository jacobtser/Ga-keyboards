import UIKit

/// One key on the keyboard. Keys are real `UIButton`s so every key is exposed
/// to VoiceOver and Switch Control.
final class KeyButton: UIButton {

    static let cornerRadius: CGFloat = 9

    let definition: KeyDefinition
    /// How far the touch target extends beyond the visible key.
    var hitOutsets: UIEdgeInsets = .zero

    private var palette: KeyboardPalette
    private var shiftActive = false
    private var returnLabel = "return"
    /// Gold bar under vowels: hold for tone and nasal forms.
    private let intonationMarker = UIView()
    /// Small dot in the corner: hold for Ga digraphs or a Latin letter.
    private let digraphMarker = UIView()

    private static let iconConfiguration = UIImage.SymbolConfiguration(pointSize: 18, weight: .medium)
    private static let labelFont = UIFont.systemFont(ofSize: 15, weight: .medium)

    init(definition: KeyDefinition, palette: KeyboardPalette) {
        self.definition = definition
        self.palette = palette
        super.init(frame: .zero)

        layer.cornerRadius = Self.cornerRadius
        layer.cornerCurve = .continuous
        layer.shadowOffset = CGSize(width: 0, height: 1.25)
        layer.shadowRadius = 0
        layer.shadowOpacity = 1
        titleLabel?.adjustsFontSizeToFitWidth = true
        titleLabel?.minimumScaleFactor = 0.55
        imageView?.contentMode = .scaleAspectFit
        accessibilityTraits.insert(.keyboardKey)
        isAccessibilityElement = true

        configureContent()
        configureMarkers()
        apply(palette: palette)
        updateAccessibilityLabel(locked: false)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.inset(by: UIEdgeInsets(
            top: -hitOutsets.top, left: -hitOutsets.left,
            bottom: -hitOutsets.bottom, right: -hitOutsets.right
        )).contains(point)
    }

    override var isHighlighted: Bool {
        didSet {
            guard isHighlighted != oldValue else { return }
            apply(palette: palette)
            if definition.action == .delete { updateDeleteIcon() }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.shadowPath = UIBezierPath(
            roundedRect: bounds,
            cornerRadius: Self.cornerRadius
        ).cgPath
        intonationMarker.frame = CGRect(x: bounds.midX - 5, y: bounds.height - 6.5, width: 10, height: 2.5)
        digraphMarker.frame = CGRect(x: bounds.width - 8.5, y: 5, width: 3.5, height: 3.5)
    }

    // MARK: - Content

    private func configureContent() {
        switch definition.action {
        case .character:
            setTitle(definition.character, for: .normal)
            titleLabel?.font = GaFont.uiFont(ofSize: 23)
        case .space:
            // Like the system keyboards, the space bar names the language: Gã.
            setTitle("Gã", for: .normal)
            titleLabel?.font = GaFont.uiFont(ofSize: 15)
        case .returnKey:
            updateReturnContent()
        default:
            if let symbolName = definition.symbolName {
                setImage(UIImage(systemName: symbolName, withConfiguration: Self.iconConfiguration), for: .normal)
                setTitle(nil, for: .normal)
            } else {
                setTitle(definition.label, for: .normal)
                titleLabel?.font = Self.labelFont
            }
        }
    }

    private func configureMarkers() {
        guard let character = definition.character, GaCharacters.hasPopup(character) else { return }
        let marker = GaCharacters.hasIntonations(character) ? intonationMarker : digraphMarker
        marker.isUserInteractionEnabled = false
        marker.layer.cornerRadius = marker === intonationMarker ? 1.25 : 1.75
        addSubview(marker)
        accessibilityHint = GaCharacters.hasIntonations(character)
            ? "Press and hold for tone and nasal forms"
            : "Press and hold for more letters"
    }

    private var isDefaultReturn: Bool { returnLabel == "return" }

    private func updateReturnContent() {
        if isDefaultReturn {
            setTitle(nil, for: .normal)
            setImage(UIImage(systemName: "return.left", withConfiguration: Self.iconConfiguration), for: .normal)
        } else {
            setImage(nil, for: .normal)
            setTitle(returnLabel, for: .normal)
            titleLabel?.font = Self.labelFont
        }
    }

    private func updateDeleteIcon() {
        let name = isHighlighted ? "delete.left.fill" : "delete.left"
        setImage(UIImage(systemName: name, withConfiguration: Self.iconConfiguration), for: .normal)
    }

    // MARK: - Appearance

    func apply(palette: KeyboardPalette) {
        self.palette = palette

        let isSpecial = definition.action != .character && definition.action != .space
        let isActiveShift = definition.action == .shift && shiftActive
        // An action return key (go, search, send ...) is filled with the
        // accent colour; a plain return looks like the other utility keys.
        let isActionReturn = definition.action == .returnKey && !isDefaultReturn
        let onAccent = isActiveShift || isActionReturn

        if isActionReturn {
            backgroundColor = isHighlighted ? palette.accentSelected : palette.accent
        } else if isActiveShift {
            backgroundColor = palette.accent
        } else if isHighlighted {
            backgroundColor = isSpecial ? palette.specialKeyPressed : palette.keyPressed
        } else {
            backgroundColor = isSpecial ? palette.specialKeyBackground : palette.keyBackground
        }

        // Hairline shadow for depth; dropped while pressed so the key reads
        // as pushed in.
        layer.shadowColor = palette.keyShadow.cgColor
        layer.shadowOpacity = isHighlighted ? 0 : 1

        let textColor: UIColor
        switch definition.action {
        case _ where onAccent:
            textColor = palette.onAccent
        case .space:
            textColor = palette.secondaryText
        default:
            textColor = palette.keyText
        }

        setTitleColor(textColor, for: .normal)
        setTitleColor(textColor, for: .highlighted)
        tintColor = textColor
        intonationMarker.backgroundColor = palette.accentHint
        digraphMarker.backgroundColor = palette.secondaryText.withAlphaComponent(0.5)
    }

    func updateShift(active: Bool, locked: Bool, returnLabel: String) {
        shiftActive = active

        switch definition.action {
        case .character:
            if let character = definition.character {
                setTitle(active ? GaCharacters.uppercase(character) : character, for: .normal)
            }
        case .shift:
            let symbol = locked ? "capslock.fill" : (active ? "shift.fill" : "shift")
            setImage(UIImage(systemName: symbol, withConfiguration: Self.iconConfiguration), for: .normal)
        case .returnKey where returnLabel != self.returnLabel:
            self.returnLabel = returnLabel
            updateReturnContent()
        default:
            break
        }

        updateAccessibilityLabel(locked: locked)
        apply(palette: palette)
    }

    func setVariantActions(_ variants: [String], target: Any, selector: Selector) {
        guard variants.count > 1 else {
            accessibilityCustomActions = nil
            return
        }
        accessibilityCustomActions = variants.dropFirst().map {
            UIAccessibilityCustomAction(name: "Type \($0)", target: target, selector: selector)
        }
    }

    private func updateAccessibilityLabel(locked: Bool) {
        switch definition.action {
        case .character:
            accessibilityLabel = title(for: .normal)
        case .shift:
            if locked {
                accessibilityLabel = "Caps lock on"
            } else {
                accessibilityLabel = shiftActive ? "Shift on" : "Shift"
            }
        case .delete:
            accessibilityLabel = "Delete"
        case .space:
            accessibilityLabel = "Space"
        case .returnKey:
            accessibilityLabel = isDefaultReturn ? "Return" : "Return (\(returnLabel))"
        case .globe:
            accessibilityLabel = "Next keyboard"
        case .mic:
            accessibilityLabel = "Voice input"
        case .toSymbols:
            accessibilityLabel = "Numbers and symbols"
        case .toMoreSymbols:
            accessibilityLabel = "More symbols"
        case .toLetters:
            accessibilityLabel = "Letters"
        }
    }
}
