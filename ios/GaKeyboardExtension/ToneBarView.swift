import UIKit

/// The strip above the keys. After a vowel it shows all six forms of that
/// vowel, so a tone or nasal mark is one tap away; otherwise it shows a short
/// hint. The left button opens the keyboard's settings.
final class ToneBarView: UIView {

    var onSettings: (() -> Void)?
    var onSelectForm: ((String) -> Void)?

    private var palette: KeyboardPalette
    private let settingsButton = UIButton(type: .system)
    private let hintLabel = UILabel()
    private var formButtons: [UIButton] = []
    private var forms: [String] = []
    private var currentIndex: Int?
    private let stripeLayer = CAReplicatorLayer()
    private let stripeTile = CALayer()

    init(palette: KeyboardPalette) {
        self.palette = palette
        super.init(frame: .zero)
        backgroundColor = .clear

        let config = UIImage.SymbolConfiguration(pointSize: 17, weight: .medium)
        settingsButton.setImage(UIImage(systemName: "slider.horizontal.3", withConfiguration: config), for: .normal)
        settingsButton.accessibilityLabel = "Keyboard settings"
        settingsButton.addTarget(self, action: #selector(settingsTapped), for: .touchUpInside)
        addSubview(settingsButton)

        hintLabel.text = "Tone marks for your last vowel show here"
        hintLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        hintLabel.textAlignment = .center
        hintLabel.adjustsFontSizeToFitWidth = true
        hintLabel.minimumScaleFactor = 0.75
        hintLabel.isAccessibilityElement = false
        addSubview(hintLabel)

        stripeLayer.addSublayer(stripeTile)
        layer.addSublayer(stripeLayer)

        apply(palette: palette)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func apply(palette: KeyboardPalette) {
        self.palette = palette
        settingsButton.tintColor = palette.secondaryText
        hintLabel.textColor = palette.secondaryText.withAlphaComponent(0.85)
        stripeLayer.isHidden = !palette.showsKenteStripe
        rebuildFormButtons()
        setNeedsLayout()
    }

    /// Shows the forms of the vowel before the cursor, or the hint.
    func show(_ vowel: GaText.TrailingVowel?) {
        let newForms = vowel.map { GaCharacters.variants(for: $0.base, uppercase: $0.isUppercase) } ?? []
        let newIndex = vowel?.formIndex
        guard newForms != forms || newIndex != currentIndex else { return }
        forms = newForms
        currentIndex = newIndex
        rebuildFormButtons()
        setNeedsLayout()
    }

    private func rebuildFormButtons() {
        formButtons.forEach { $0.removeFromSuperview() }
        formButtons = forms.enumerated().map { (index, form) -> UIButton in
            let button = UIButton(type: .custom)
            button.setTitle(form, for: .normal)
            button.titleLabel?.font = GaFont.uiFont(ofSize: 22)
            let isCurrent = index == currentIndex
            button.setTitleColor(isCurrent ? palette.accentText : palette.keyText, for: .normal)
            button.backgroundColor = isCurrent ? palette.accent : .clear
            button.layer.cornerRadius = 8
            button.layer.cornerCurve = .continuous
            button.tag = index
            button.accessibilityLabel = form
            button.accessibilityHint = GaCharacters.formNames[index]
            if isCurrent { button.accessibilityTraits.insert(.selected) }
            button.addTarget(self, action: #selector(formTapped(_:)), for: .touchUpInside)
            button.addTarget(self, action: #selector(formTouchDown(_:)), for: .touchDown)
            button.addTarget(self, action: #selector(formTouchUp(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel])
            addSubview(button)
            return button
        }
        hintLabel.isHidden = !forms.isEmpty
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let side: CGFloat = 44
        settingsButton.frame = CGRect(x: 2, y: 0, width: side, height: bounds.height)

        let available = CGRect(x: side + 4, y: 0, width: bounds.width - (side + 4) * 2, height: bounds.height)
        hintLabel.frame = available

        if !formButtons.isEmpty {
            let gap: CGFloat = 4
            let count = CGFloat(formButtons.count)
            let width = min(58, (available.width - gap * (count - 1)) / count)
            let total = width * count + gap * (count - 1)
            var x = available.midX - total / 2
            let height = min(bounds.height - 6, 36)
            for button in formButtons {
                button.frame = CGRect(x: x, y: (bounds.height - height) / 2, width: width, height: height)
                x += width + gap
            }
        }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let stripeHeight: CGFloat = 2
        let tileWidth: CGFloat = 40
        stripeLayer.frame = CGRect(x: 0, y: bounds.height - stripeHeight, width: bounds.width, height: stripeHeight)
        stripeLayer.instanceCount = Int(ceil(bounds.width / tileWidth)) + 1
        stripeLayer.instanceTransform = CATransform3DMakeTranslation(tileWidth, 0, 0)
        stripeTile.frame = CGRect(x: 0, y: 0, width: tileWidth, height: stripeHeight)
        stripeTile.sublayers?.forEach { $0.removeFromSuperlayer() }
        let colors = KeyboardThemes.kenteStripe
        let segment = tileWidth / CGFloat(colors.count)
        for (index, color) in colors.enumerated() {
            let piece = CALayer()
            piece.backgroundColor = color.cgColor
            piece.frame = CGRect(x: CGFloat(index) * segment, y: 0, width: segment, height: stripeHeight)
            stripeTile.addSublayer(piece)
        }
        CATransaction.commit()
    }

    @objc private func settingsTapped() {
        onSettings?()
    }

    @objc private func formTapped(_ sender: UIButton) {
        guard forms.indices.contains(sender.tag) else { return }
        onSelectForm?(forms[sender.tag])
    }

    @objc private func formTouchDown(_ sender: UIButton) {
        guard sender.tag != currentIndex else { return }
        sender.backgroundColor = palette.functionKey.withAlphaComponent(0.6)
    }

    @objc private func formTouchUp(_ sender: UIButton) {
        guard sender.tag != currentIndex else { return }
        sender.backgroundColor = .clear
    }
}
