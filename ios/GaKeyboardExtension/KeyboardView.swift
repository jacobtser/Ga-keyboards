import UIKit

protocol KeyboardViewDelegate: AnyObject {
    func keyboardView(_ keyboardView: KeyboardView, didInput text: String)
    func keyboardViewDidDelete(_ keyboardView: KeyboardView)
    func keyboardViewDidSpace(_ keyboardView: KeyboardView)
    func keyboardViewDidReturn(_ keyboardView: KeyboardView)
    func keyboardViewDidGlobe(_ keyboardView: KeyboardView)
    func keyboardViewDidMic(_ keyboardView: KeyboardView)
}

/// A custom-drawn-style keyboard built from real UIButtons, so every key is
/// exposed to VoiceOver and Switch Control. Vowels add a long-press strip with
/// all six written forms and matching accessibility custom actions.
final class KeyboardView: UIView {

    weak var delegate: KeyboardViewDelegate?

    var themeMode: KeyboardThemeMode = .system {
        didSet { applyPalette() }
    }

    var soundEnabled = true
    var hapticsEnabled = true

    private(set) var palette: KeyboardPalette = KeyboardThemes.dark

    private enum ShiftState {
        case off
        case oneShot
        case locked
    }

    /// Receives globe-key touches so iOS can switch keyboards (tap) or show
    /// the keyboard list (long press), as Apple requires.
    weak var inputModeController: UIInputViewController?

    private var page: KeyboardPage = .letters
    private var showsGlobe = true
    private var rows: [KeyRowDefinition] = KeyboardLayouts.rows(for: .letters)
    private var buttons: [KeyButton] = []
    private var shiftState: ShiftState = .off
    private var userShift = false
    private var autoShift = false
    private var lastShiftTapTime: CFTimeInterval = 0
    private var returnLabel = "return"

    private var activePopup: AccentPopupView?
    private var suppressedButtons = Set<ObjectIdentifier>()
    private var accessibilityVariantsByName: [String: String] = [:]

    private var deleteStartTimer: Timer?
    private var deleteRepeatTimer: Timer?

    private var noticeLabel: UILabel?
    private var noticeHideWorkItem: DispatchWorkItem?

    private let impactGenerator = UIImpactFeedbackGenerator(style: .light)
    private let longPressGenerator = UIImpactFeedbackGenerator(style: .medium)

    private let sidePadding: CGFloat = 5
    private let topPadding: CGFloat = 6
    private let bottomPadding: CGFloat = 8
    private let keyGap: CGFloat = 6
    private let keyCornerRadius: CGFloat = 9
    private let popupPadding: CGFloat = 5

    private var rowHeight: CGFloat {
        if traitCollection.verticalSizeClass == .compact {
            return 42
        }
        if traitCollection.userInterfaceIdiom == .pad {
            return 56
        }
        return 50
    }

    // MARK: - Lifecycle

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        isMultipleTouchEnabled = false
        isOpaque = true
        applyPalette()
        rebuildKeys()
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: preferredHeight(bottomInset: 0))
    }

    func preferredHeight(bottomInset: CGFloat) -> CGFloat {
        topPadding
            + CGFloat(rows.count) * rowHeight
            + CGFloat(max(0, rows.count - 1)) * keyGap
            + bottomPadding
            + max(0, bottomInset)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0 else { return }

        let contentWidth = max(1, bounds.width - sidePadding * 2)
        var y = topPadding
        var buttonIndex = 0

        for (rowIndex, row) in rows.enumerated() {
            var totalWeight = row.inset * 2
            row.keys.forEach { totalWeight += $0.weight }
            let unit = contentWidth / max(totalWeight, 0.001)
            var x = sidePadding + row.inset * unit

            for (keyIndex, key) in row.keys.enumerated() {
                let cellWidth = key.weight * unit
                let cell = CGRect(x: x, y: y, width: cellWidth, height: rowHeight)
                if buttonIndex < buttons.count {
                    let frame = cell.insetBy(dx: keyGap / 2, dy: 0)
                    buttons[buttonIndex].frame = frame
                    // Touch target covers the gaps around the key and, for outer
                    // keys, the keyboard edges, so no tap lands on dead space.
                    buttons[buttonIndex].hitOutsets = UIEdgeInsets(
                        top: rowIndex == 0 ? frame.minY : keyGap / 2,
                        left: keyIndex == 0 ? frame.minX : keyGap / 2,
                        bottom: rowIndex == rows.count - 1 ? max(0, bounds.height - frame.maxY) : keyGap / 2,
                        right: keyIndex == row.keys.count - 1 ? max(0, bounds.width - frame.maxX) : keyGap / 2
                    )
                }
                buttonIndex += 1
                x += cellWidth
            }

            y += rowHeight + keyGap
        }

        layoutNoticeIfNeeded()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard let previous = previousTraitCollection else { return }

        if previous.userInterfaceStyle != traitCollection.userInterfaceStyle {
            applyPalette()
        }
        if previous.verticalSizeClass != traitCollection.verticalSizeClass ||
            previous.userInterfaceIdiom != traitCollection.userInterfaceIdiom {
            invalidateIntrinsicContentSize()
            setNeedsLayout()
        }
    }

    deinit {
        abortDeleteRepeat()
        noticeHideWorkItem?.cancel()
    }

    // MARK: - Configuration

    func applySettings(themeMode: KeyboardThemeMode, sound: Bool, haptics: Bool) {
        self.themeMode = themeMode
        soundEnabled = sound
        hapticsEnabled = haptics
    }

    func setReturnLabel(_ label: String) {
        guard label != returnLabel else { return }
        returnLabel = label
        updateShiftUI()
    }

    func beginInput(startPage: KeyboardPage = .letters, showsGlobe: Bool = true) {
        dismissPopup()
        abortDeleteRepeat()
        page = startPage
        self.showsGlobe = showsGlobe
        rows = KeyboardLayouts.rows(for: startPage, showsGlobe: showsGlobe)
        shiftState = .off
        userShift = false
        autoShift = false
        lastShiftTapTime = 0
        rebuildKeys()
        setNeedsLayout()
    }

    /// Called by the controller whenever the editor reports a new caps mode.
    /// A manual shift tap always wins until the next character is committed.
    func setAutoShift(_ caps: Bool) {
        autoShift = caps
        guard !userShift, shiftState != .locked else { return }

        let newState: ShiftState = caps ? .oneShot : .off
        if newState != shiftState {
            shiftState = newState
            updateShiftUI()
        }
    }

    func showNotice(_ text: String) {
        noticeHideWorkItem?.cancel()

        let label: UILabel
        if let existing = noticeLabel {
            label = existing
        } else {
            label = UILabel()
            label.numberOfLines = 0
            label.textAlignment = .center
            label.font = UIFont.systemFont(ofSize: 12, weight: .medium)
            label.textColor = .white
            label.layer.cornerRadius = 10
            label.layer.masksToBounds = true
            label.isAccessibilityElement = false
            addSubview(label)
            noticeLabel = label
        }

        label.text = text
        label.backgroundColor = palette.noticeBackground
        label.alpha = 1
        bringSubviewToFront(label)
        setNeedsLayout()
        layoutIfNeeded()

        let hide = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            UIView.animate(
                withDuration: 0.25,
                animations: { self.noticeLabel?.alpha = 0 },
                completion: { _ in
                    self.noticeLabel?.removeFromSuperview()
                    self.noticeLabel = nil
                }
            )
        }
        noticeHideWorkItem = hide
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0, execute: hide)

        UIAccessibility.post(notification: .announcement, argument: text)
    }

    private func layoutNoticeIfNeeded() {
        guard let label = noticeLabel else { return }
        let available = CGSize(
            width: max(80, bounds.width - 32),
            height: .greatestFiniteMagnitude
        )
        let textSize = label.sizeThatFits(available)
        let width = min(max(80, bounds.width - 24), textSize.width + 30)
        let height = textSize.height + 14
        label.frame = CGRect(
            x: max(12, (bounds.width - width) / 2),
            y: 8,
            width: width,
            height: height
        )
    }

    // MARK: - Key construction

    private func rebuildKeys() {
        buttons.forEach { $0.removeFromSuperview() }
        buttons.removeAll()

        for (rowIndex, row) in rows.enumerated() {
            for (keyIndex, key) in row.keys.enumerated() {
                let button = KeyButton(
                    keyID: rowIndex * 100 + keyIndex,
                    definition: key,
                    palette: palette
                )
                button.addTarget(self, action: #selector(keyTouchDown(_:)), for: .touchDown)
                if key.action == .globe, let controller = inputModeController {
                    button.addTarget(
                        controller,
                        action: #selector(UIInputViewController.handleInputModeList(from:with:)),
                        for: .allTouchEvents
                    )
                } else {
                    button.addTarget(self, action: #selector(keyTapped(_:)), for: .touchUpInside)
                }

                if key.action == .delete {
                    button.addTarget(
                        self,
                        action: #selector(stopDeleteRepeat),
                        for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit]
                    )
                }

                if key.action == .shift {
                    let longPress = UILongPressGestureRecognizer(
                        target: self,
                        action: #selector(handleShiftLongPress(_:))
                    )
                    longPress.minimumPressDuration = 0.45
                    button.addGestureRecognizer(longPress)
                }

                if key.action == .character,
                   let character = key.character,
                   GaCharacters.hasPopup(character) {
                    let longPress = UILongPressGestureRecognizer(
                        target: self,
                        action: #selector(handleVowelLongPress(_:))
                    )
                    longPress.minimumPressDuration = 0.28
                    longPress.cancelsTouchesInView = false
                    button.addGestureRecognizer(longPress)
                }

                addSubview(button)
                buttons.append(button)
            }
        }

        updateShiftUI()
        if let notice = noticeLabel {
            bringSubviewToFront(notice)
        }
        setNeedsLayout()
    }

    private func applyPalette() {
        palette = KeyboardThemes.palette(
            mode: themeMode,
            traitCollection: traitCollection
        )
        backgroundColor = palette.background
        buttons.forEach { $0.apply(palette: palette) }
        activePopup?.apply(palette: palette)
        noticeLabel?.backgroundColor = palette.noticeBackground
    }

    // MARK: - Shift

    private func displayCharacter(_ character: String) -> String {
        shiftState == .off ? character : GaCharacters.uppercase(character)
    }

    private func input(_ text: String) {
        delegate?.keyboardView(self, didInput: text)
        if shiftState != .locked {
            shiftState = .off
            userShift = false
        }
        autoShift = false
        updateShiftUI()
    }

    private func consumeOneShotShift() {
        guard shiftState == .oneShot else { return }
        shiftState = .off
        userShift = false
        autoShift = false
        updateShiftUI()
    }

    private func toggleShift() {
        guard page == .letters else { return }
        let now = CACurrentMediaTime()

        switch shiftState {
        case .locked:
            shiftState = .off
            userShift = false
        case .oneShot:
            if now - lastShiftTapTime <= 0.35 {
                shiftState = .locked
                userShift = true
            } else {
                shiftState = .off
                userShift = false
            }
        case .off:
            shiftState = .oneShot
            userShift = true
        }

        lastShiftTapTime = now
        updateShiftUI()
    }

    private func updateShiftUI() {
        let active = shiftState != .off
        accessibilityVariantsByName.removeAll(keepingCapacity: true)

        for button in buttons {
            button.updateShift(
                active: active,
                locked: shiftState == .locked,
                returnLabel: returnLabel
            )

            if let character = button.definition.character,
               GaCharacters.hasPopup(character) {
                let variants = GaCharacters.popupVariants(for: character, uppercase: active)
                variants.dropFirst().forEach {
                    accessibilityVariantsByName["Type \($0)"] = $0
                }
                button.setVariantActions(
                    variants,
                    target: self,
                    selector: #selector(handleAccessibilityVariant(_:))
                )
            }
        }
    }

    // MARK: - Touch handling

    @objc private func keyTouchDown(_ sender: KeyButton) {
        impactGenerator.prepare()
        playKeyFeedback()

        if sender.definition.action == .delete {
            beginDeleteRepeat()
        }
    }

    @objc private func keyTapped(_ sender: KeyButton) {
        if suppressedButtons.contains(ObjectIdentifier(sender)) {
            return
        }

        switch sender.definition.action {
        case .character:
            guard let character = sender.definition.character else { return }
            input(displayCharacter(character))
        case .shift:
            toggleShift()
        case .delete:
            break // Deleted on touch down so holding repeats predictably.
        case .space:
            consumeOneShotShift()
            delegate?.keyboardViewDidSpace(self)
        case .returnKey:
            consumeOneShotShift()
            delegate?.keyboardViewDidReturn(self)
        case .globe:
            delegate?.keyboardViewDidGlobe(self)
        case .mic:
            delegate?.keyboardViewDidMic(self)
        case .toSymbols:
            setPage(.symbols)
        case .toMoreSymbols:
            setPage(.moreSymbols)
        case .toLetters:
            setPage(.letters)
        }
    }

    private func setPage(_ newPage: KeyboardPage) {
        guard newPage != page else { return }
        dismissPopup()
        abortDeleteRepeat()
        page = newPage
        rows = KeyboardLayouts.rows(for: newPage, showsGlobe: showsGlobe)
        shiftState = newPage == .letters && autoShift ? .oneShot : .off
        userShift = false
        lastShiftTapTime = 0
        rebuildKeys()
        setNeedsLayout()
    }

    private func playKeyFeedback() {
        if hapticsEnabled {
            impactGenerator.impactOccurred()
        }
        if soundEnabled {
            UIDevice.current.playInputClick()
        }
    }

    private func playLongPressFeedback() {
        guard hapticsEnabled else { return }
        longPressGenerator.prepare()
        longPressGenerator.impactOccurred()
    }

    // MARK: - Delete repeat

    private func beginDeleteRepeat() {
        abortDeleteRepeat()
        delegate?.keyboardViewDidDelete(self)

        let start = Timer(timeInterval: 0.36, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            let repeatTimer = Timer(timeInterval: 0.055, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                self.delegate?.keyboardViewDidDelete(self)
            }
            self.deleteRepeatTimer = repeatTimer
            RunLoop.main.add(repeatTimer, forMode: .common)
        }
        deleteStartTimer = start
        RunLoop.main.add(start, forMode: .common)
    }

    @objc private func stopDeleteRepeat() {
        abortDeleteRepeat()
    }

    private func abortDeleteRepeat() {
        deleteStartTimer?.invalidate()
        deleteStartTimer = nil
        deleteRepeatTimer?.invalidate()
        deleteRepeatTimer = nil
    }

    // MARK: - Accent popup

    @objc private func handleVowelLongPress(_ recognizer: UILongPressGestureRecognizer) {
        guard let button = recognizer.view as? KeyButton else { return }

        switch recognizer.state {
        case .began:
            guard activePopup == nil,
                  let popup = makeAccentPopup(for: button) else { return }
            suppressedButtons.insert(ObjectIdentifier(button))
            addSubview(popup)
            activePopup = popup
            playLongPressFeedback()
            UIAccessibility.post(
                notification: .announcement,
                argument: "Intonation choices for \(button.definition.character ?? "")"
            )

        case .changed:
            guard let popup = activePopup else { return }
            let point = convert(recognizer.location(in: self), to: popup)
            popup.selectedIndex = popup.index(at: point) ?? -1

        case .ended:
            guard let popup = activePopup else { return }
            let pointInSelf = recognizer.location(in: self)
            let pointInPopup = convert(pointInSelf, to: popup)

            if let index = popup.index(at: pointInPopup) {
                input(popup.variants[index])
            } else if button.frame.contains(pointInSelf) {
                input(popup.variants[0])
            }

            dismissPopup()
            suppressTap(for: button)

        case .cancelled, .failed:
            dismissPopup()
            suppressTap(for: button)

        default:
            break
        }
    }

    @objc private func handleShiftLongPress(_ recognizer: UILongPressGestureRecognizer) {
        guard let button = recognizer.view as? KeyButton else { return }

        switch recognizer.state {
        case .began:
            guard page == .letters else { return }
            suppressedButtons.insert(ObjectIdentifier(button))
            shiftState = .locked
            userShift = true
            lastShiftTapTime = 0
            updateShiftUI()
            playLongPressFeedback()
        case .ended, .cancelled, .failed:
            suppressTap(for: button)
        default:
            break
        }
    }

    private func suppressTap(for button: KeyButton) {
        let identifier = ObjectIdentifier(button)
        suppressedButtons.insert(identifier)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.suppressedButtons.remove(identifier)
        }
    }

    private func makeAccentPopup(for button: KeyButton) -> AccentPopupView? {
        guard let base = button.definition.character,
              GaCharacters.hasPopup(base) else { return nil }

        let variants = GaCharacters.popupVariants(for: base, uppercase: shiftState != .off)
        guard variants.count > 1 else { return nil }

        var fontSize: CGFloat = 21
        var font = GaFont.uiFont(ofSize: fontSize)
        var cellWidth = max(rowHeight * 0.92, variants.map {
            ($0 as NSString).size(withAttributes: [.font: font]).width + 18
        }.max() ?? rowHeight)
        var totalWidth = cellWidth * CGFloat(variants.count)
            + keyGap * CGFloat(variants.count - 1)
        let maximumWidth = bounds.width - (sidePadding + popupPadding) * 2

        while totalWidth > maximumWidth && fontSize > 13 {
            fontSize -= 0.75
            font = GaFont.uiFont(ofSize: fontSize)
            cellWidth = max(rowHeight * 0.78, variants.map {
                ($0 as NSString).size(withAttributes: [.font: font]).width + 12
            }.max() ?? rowHeight)
            totalWidth = cellWidth * CGFloat(variants.count)
                + keyGap * CGFloat(variants.count - 1)
        }

        if totalWidth > maximumWidth {
            cellWidth = max(
                24,
                (maximumWidth - keyGap * CGFloat(variants.count - 1))
                    / CGFloat(variants.count)
            )
            totalWidth = cellWidth * CGFloat(variants.count)
                + keyGap * CGFloat(variants.count - 1)
        }

        let source = button.frame
        var top = source.minY - rowHeight - keyGap
        if top < 1 {
            top = source.maxY + keyGap
        }
        top = min(max(popupPadding, top), max(popupPadding, bounds.height - rowHeight - popupPadding))

        let edge = sidePadding + popupPadding
        let maximumLeft = max(edge, bounds.width - edge - totalWidth)
        let left = min(
            max(source.midX - totalWidth / 2, edge),
            maximumLeft
        )

        return AccentPopupView(
            frame: CGRect(
                x: left - popupPadding,
                y: top - popupPadding,
                width: totalWidth + popupPadding * 2,
                height: rowHeight + popupPadding * 2
            ),
            variants: variants,
            cellWidth: cellWidth,
            cellHeight: rowHeight,
            gap: keyGap,
            padding: popupPadding,
            font: font,
            palette: palette
        )
    }

    private func dismissPopup() {
        activePopup?.removeFromSuperview()
        activePopup = nil
    }

    // MARK: - Accessibility actions

    @objc private func handleAccessibilityVariant(_ action: UIAccessibilityCustomAction) -> Bool {
        guard let text = accessibilityVariantsByName[action.name] else { return false }
        input(text)
        return true
    }
}

// MARK: - Key button

private final class KeyButton: UIButton {

    let keyID: Int
    let definition: KeyDefinition
    /// How far the touch target extends beyond the visible key.
    var hitOutsets: UIEdgeInsets = .zero

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.inset(by: UIEdgeInsets(
            top: -hitOutsets.top, left: -hitOutsets.left,
            bottom: -hitOutsets.bottom, right: -hitOutsets.right
        )).contains(point)
    }

    private var palette: KeyboardPalette
    private var shiftActive = false
    private let accentDot = UIView()

    init(keyID: Int, definition: KeyDefinition, palette: KeyboardPalette) {
        self.keyID = keyID
        self.definition = definition
        self.palette = palette
        super.init(frame: .zero)

        layer.cornerRadius = 9
        layer.shadowOffset = CGSize(width: 0, height: 1.25)
        layer.shadowRadius = 0
        layer.shadowOpacity = 1
        titleLabel?.adjustsFontSizeToFitWidth = true
        titleLabel?.minimumScaleFactor = 0.55
        imageView?.contentMode = .scaleAspectFit
        accessibilityTraits.insert(.keyboardKey)
        isAccessibilityElement = true

        if let symbolName = definition.symbolName {
            let configuration = UIImage.SymbolConfiguration(pointSize: 19, weight: .regular)
            setImage(
                UIImage(systemName: symbolName, withConfiguration: configuration),
                for: .normal
            )
            setTitle(nil, for: .normal)
        } else if definition.action == .character, let character = definition.character {
            setTitle(character, for: .normal)
            titleLabel?.font = GaFont.uiFont(ofSize: 23)
        } else {
            setTitle(definition.label, for: .normal)
            titleLabel?.font = UIFont.systemFont(
                ofSize: definition.action == .returnKey ? 14 : 13,
                weight: .regular
            )
        }

        if let character = definition.character, GaCharacters.hasPopup(character) {
            accentDot.isUserInteractionEnabled = false
            accentDot.backgroundColor = palette.accentHint
            accentDot.layer.cornerRadius = 1.25
            addSubview(accentDot)
            accessibilityHint = "Press and hold for intonation choices"
        }

        apply(palette: palette)
        updateAccessibilityLabel(locked: false)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isHighlighted: Bool {
        didSet { apply(palette: palette) }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.shadowPath = UIBezierPath(
            roundedRect: bounds,
            cornerRadius: layer.cornerRadius
        ).cgPath
        if accentDot.superview != nil {
            // Gold marker: this vowel has an intonation strip.
            accentDot.frame = CGRect(
                x: bounds.midX - 5,
                y: bounds.height - 6.5,
                width: 10,
                height: 2.5
            )
        }
    }

    func apply(palette: KeyboardPalette) {
        self.palette = palette

        let isSpecial = definition.action != .character
        let isActiveShift = definition.action == .shift && shiftActive
        let isReturn = definition.action == .returnKey

        if isReturn {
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
        if isActiveShift || isReturn {
            textColor = palette.onAccent
        } else {
            switch definition.action {
            case .space, .toSymbols, .toMoreSymbols, .toLetters:
                textColor = palette.secondaryText
            default:
                textColor = palette.keyText
            }
        }

        setTitleColor(textColor, for: .normal)
        setTitleColor(textColor, for: .highlighted)
        tintColor = textColor
        accentDot.backgroundColor = palette.accentHint
    }

    func updateShift(active: Bool, locked: Bool, returnLabel: String) {
        shiftActive = active

        if definition.action == .character, let character = definition.character {
            setTitle(active ? GaCharacters.uppercase(character) : character, for: .normal)
        } else if definition.action == .shift {
            let symbol = locked ? "capslock.fill" : "shift.fill"
            let configuration = UIImage.SymbolConfiguration(pointSize: 19, weight: .regular)
            setImage(
                UIImage(systemName: symbol, withConfiguration: configuration),
                for: .normal
            )
        } else if definition.action == .returnKey {
            setTitle(returnLabel, for: .normal)
        }

        updateAccessibilityLabel(locked: locked)
        apply(palette: palette)
    }

    func setVariantActions(
        _ variants: [String],
        target: Any,
        selector: Selector
    ) {
        guard variants.count > 1 else {
            accessibilityCustomActions = nil
            return
        }
        accessibilityCustomActions = variants.dropFirst().map {
            UIAccessibilityCustomAction(
                name: "Type \($0)",
                target: target,
                selector: selector
            )
        }
    }

    private func updateAccessibilityLabel(locked: Bool) {
        switch definition.action {
        case .character:
            accessibilityLabel = title(for: .normal)
        case .shift:
            if locked {
                accessibilityLabel = "Caps lock on"
            } else if shiftActive {
                accessibilityLabel = "Shift on"
            } else {
                accessibilityLabel = "Shift"
            }
        case .delete:
            accessibilityLabel = "Delete"
        case .space:
            accessibilityLabel = "Space"
        case .returnKey:
            let label = title(for: .normal) ?? "return"
            accessibilityLabel = label == "return" ? "Return" : "Return (\(label))"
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

// MARK: - Accent strip

private final class AccentPopupView: UIView {

    let variants: [String]

    var selectedIndex: Int = -1 {
        didSet { updateSelection() }
    }

    private let labels: [UILabel]
    private let cellWidth: CGFloat
    private let gap: CGFloat
    private var palette: KeyboardPalette

    /// One raised card holds every form; the selected one is filled with the
    /// accent colour.
    init(
        frame: CGRect,
        variants: [String],
        cellWidth: CGFloat,
        cellHeight: CGFloat,
        gap: CGFloat,
        padding: CGFloat,
        font: UIFont,
        palette: KeyboardPalette
    ) {
        self.variants = variants
        self.cellWidth = cellWidth
        self.gap = gap
        self.palette = palette

        var madeLabels: [UILabel] = []
        for (index, variant) in variants.enumerated() {
            let label = UILabel(
                frame: CGRect(
                    x: padding + CGFloat(index) * (cellWidth + gap),
                    y: padding,
                    width: cellWidth,
                    height: cellHeight
                )
            )
            label.text = variant
            label.font = font
            label.textAlignment = .center
            label.layer.cornerRadius = 9
            label.layer.masksToBounds = true
            label.isAccessibilityElement = false
            madeLabels.append(label)
        }
        self.labels = madeLabels

        super.init(frame: frame)
        layer.cornerRadius = 14
        layer.borderWidth = 1
        layer.shadowOffset = CGSize(width: 0, height: 2)
        layer.shadowRadius = 0
        layer.shadowOpacity = 1
        layer.shadowPath = UIBezierPath(
            roundedRect: bounds,
            cornerRadius: 14
        ).cgPath
        labels.forEach { addSubview($0) }
        updateSelection()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func index(at point: CGPoint) -> Int? {
        labels.firstIndex { $0.frame.contains(point) }
    }

    func apply(palette: KeyboardPalette) {
        self.palette = palette
        updateSelection()
    }

    private func updateSelection() {
        backgroundColor = palette.popupBackground
        layer.borderColor = palette.popupBorder.cgColor
        layer.shadowColor = palette.keyShadow.cgColor
        for (index, label) in labels.enumerated() {
            let selected = index == selectedIndex
            label.backgroundColor = selected ? palette.accent : .clear
            label.textColor = selected ? palette.onAccent : palette.keyText
        }
    }
}
