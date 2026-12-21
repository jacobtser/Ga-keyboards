import UIKit

/// One key on the keyboard. Keys don't handle touches themselves (the
/// keyboard view tracks every finger so fast typing never drops a letter),
/// but each key is a full accessibility element for VoiceOver users.
final class KeyCapView: UIView {

    enum Style {
        case letter
        case function
        case accent
    }

    let definition: KeyDefinition

    /// Called when VoiceOver activates the key.
    var onAccessibilityActivate: (() -> Void)?

    var isPressed = false {
        didSet { if isPressed != oldValue { refreshColors() } }
    }

    /// Hides the key's own label while a pop-up balloon covers it.
    var isCoveredByPopup = false {
        didSet { if isCoveredByPopup != oldValue { refreshColors() } }
    }

    /// Dims labels while the space bar is moving the cursor (as iOS does).
    var isDimmed = false {
        didSet { if isDimmed != oldValue { refreshColors() } }
    }

    var isEnabled = true {
        didSet { if isEnabled != oldValue { refreshColors() } }
    }

    private(set) var style: Style
    private var palette: KeyboardPalette
    private let capLayer = CALayer()
    private let label = UILabel()
    private let imageView = UIImageView()
    /// A small dot on keys that open a strip when held.
    private let alternatesDot = CALayer()
    private var fontSize: CGFloat = 23

    init(definition: KeyDefinition, palette: KeyboardPalette) {
        self.definition = definition
        self.palette = palette
        self.style = definition.isLetterStyle ? .letter : .function
        super.init(frame: .zero)

        isUserInteractionEnabled = false
        isOpaque = false
        backgroundColor = .clear

        capLayer.cornerRadius = 5.5
        capLayer.cornerCurve = .continuous
        capLayer.shadowOpacity = 1
        capLayer.shadowRadius = 0
        capLayer.shadowOffset = CGSize(width: 0, height: 1)
        layer.addSublayer(capLayer)

        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        label.baselineAdjustment = .alignCenters
        addSubview(label)

        imageView.contentMode = .center
        addSubview(imageView)

        alternatesDot.isHidden = true
        alternatesDot.cornerRadius = 1.75
        layer.addSublayer(alternatesDot)

        isAccessibilityElement = true
        accessibilityTraits = [.keyboardKey]
        refreshContent(shift: .off, returnLabel: "return")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    // MARK: Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        capLayer.frame = bounds
        capLayer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: capLayer.cornerRadius).cgPath

        alternatesDot.frame = CGRect(x: bounds.maxX - 7.5, y: 4, width: 3.5, height: 3.5)
        CATransaction.commit()

        let inset = bounds.insetBy(dx: 2, dy: 0)
        label.frame = inset
        imageView.frame = bounds
    }

    func setFontSize(_ size: CGFloat) {
        guard size != fontSize else { return }
        fontSize = size
        refreshFont()
    }

    // MARK: Content

    enum ShiftDisplay {
        case off
        case on
        case locked
    }

    func apply(palette: KeyboardPalette) {
        self.palette = palette
        refreshColors()
    }

    func setStyle(_ newStyle: Style) {
        guard newStyle != style else { return }
        style = newStyle
        refreshColors()
    }

    /// Updates the label for the shift state and, for the return key, the
    /// label the text field asks for.
    func refreshContent(shift: ShiftDisplay, returnLabel: String) {
        switch definition.action {
        case let .character(value):
            let shown = shift == .off ? value : GaCharacters.uppercase(value)
            label.text = shown
            accessibilityLabel = shown
            if GaCharacters.isVowel(value) {
                accessibilityHint = "Swipe up or down for tone marks."
            } else if GaCharacters.hasPopup(value) {
                accessibilityHint = "Swipe up or down for more letters."
            }
            alternatesDot.isHidden = !GaCharacters.hasPopup(value)
        case .shift:
            let name: String
            switch shift {
            case .off: name = "shift"
            case .on: name = "shift.fill"
            case .locked: name = "capslock.fill"
            }
            setSymbol(name)
            accessibilityLabel = shift == .locked ? "Caps lock" : "Shift"
            accessibilityValue = shift == .off ? nil : "On"
            setStyle(shift == .off ? .function : .letter)
        case .delete:
            setSymbol(definition.symbolName ?? "delete.left")
            accessibilityLabel = "Delete"
        case .space:
            label.text = definition.label ?? "space"
            accessibilityLabel = "Space"
        case .returnKey:
            label.text = returnLabel
            accessibilityLabel = returnLabel
        case .globe:
            setSymbol("globe")
            accessibilityLabel = "Next keyboard"
        case .dismiss:
            setSymbol(definition.symbolName ?? "keyboard.chevron.compact.down")
            accessibilityLabel = "Hide keyboard"
        case let .page(page):
            label.text = definition.label
            switch page {
            case .letters: accessibilityLabel = "Letters"
            case .symbols: accessibilityLabel = "Numbers"
            case .moreSymbols: accessibilityLabel = "More symbols"
            }
        }
        refreshFont()
        refreshColors()
    }

    private func setSymbol(_ name: String) {
        let pointSize: CGFloat = fontSize > 24 ? 21 : 18
        let config = UIImage.SymbolConfiguration(pointSize: pointSize, weight: .regular)
        imageView.image = UIImage(systemName: name, withConfiguration: config)
        label.text = nil
    }

    private func refreshFont() {
        switch definition.action {
        case .character:
            label.font = UIFont.systemFont(ofSize: fontSize, weight: .regular)
        case .space:
            label.font = UIFont.systemFont(ofSize: max(14, fontSize * 0.64), weight: .medium)
        default:
            label.font = UIFont.systemFont(ofSize: max(15, fontSize * 0.7), weight: .regular)
        }
    }

    private var contentAlphaValue: CGFloat {
        (isCoveredByPopup || isDimmed) ? 0 : (isEnabled ? 1 : 0.4)
    }

    private func refreshColors() {
        let fill: UIColor
        var text = palette.keyText
        switch style {
        case .letter:
            fill = isPressed ? palette.letterKeyPressed : palette.letterKey
        case .function:
            fill = isPressed ? palette.functionKeyPressed : palette.functionKey
        case .accent:
            fill = isPressed ? palette.functionKeyPressed : palette.accent
            text = isPressed ? palette.keyText : palette.accentText
        }
        if case .space = definition.action {
            text = palette.secondaryText
        }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        capLayer.backgroundColor = fill.cgColor
        capLayer.shadowColor = palette.keyShadow.cgColor
        alternatesDot.backgroundColor = palette.secondaryText.withAlphaComponent(0.55).cgColor
        alternatesDot.opacity = Float(contentAlphaValue)
        CATransaction.commit()

        let contentAlpha = contentAlphaValue
        label.textColor = text
        imageView.tintColor = text
        label.alpha = contentAlpha
        imageView.alpha = contentAlpha
    }

    // MARK: Accessibility

    override func accessibilityActivate() -> Bool {
        onAccessibilityActivate?()
        return onAccessibilityActivate != nil
    }
}
