import UIKit

protocol KeyboardViewDelegate: AnyObject {
    func keyboardView(_ keyboardView: KeyboardView, didInput text: String)
    func keyboardViewDidDelete(_ keyboardView: KeyboardView)
    func keyboardViewDidSpace(_ keyboardView: KeyboardView)
    func keyboardViewDidReturn(_ keyboardView: KeyboardView)
    func keyboardViewDidGlobe(_ keyboardView: KeyboardView)
    func keyboardViewDidMic(_ keyboardView: KeyboardView)
}

/// The Ga keyboard, built from real UIButtons so every key is exposed to
/// VoiceOver and Switch Control. Vowels have a long-press strip with all six
/// written forms; g, k, n, ŋ, s, t, h and j offer the Ga digraphs; ɛ, ŋ and ɔ
/// also offer q, x and c. Every strip has matching accessibility actions.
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
    /// Where the long press began; small wobbles around it keep the plain form.
    private var stripTouchStart: CGPoint = .zero
    private var suppressedButtons = Set<ObjectIdentifier>()
    private var accessibilityVariantsByName: [String: String] = [:]

    private var deleteStartTimer: Timer?
    private var deleteRepeatTimer: Timer?

    private var noticeLabel: UILabel?
    private var noticeHideWorkItem: DispatchWorkItem?

    private let impactGenerator = UIImpactFeedbackGenerator(style: .light)
    private let longPressGenerator = UIImpactFeedbackGenerator(style: .medium)
    private let selectionGenerator = UISelectionFeedbackGenerator()

    private let kenteStripe = KenteStripeView()
    private lazy var keyPreview = KeyPreviewView(palette: palette)

    private let sidePadding: CGFloat = 5
    private let topPadding: CGFloat = KenteStripeView.height + 7
    private let bottomPadding: CGFloat = 8
    private let keyGap: CGFloat = 6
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
        addSubview(kenteStripe)
        keyPreview.hide()
        addSubview(keyPreview)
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

        kenteStripe.frame = CGRect(x: 0, y: 0, width: bounds.width, height: KenteStripeView.height)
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

        for row in rows {
            for key in row.keys {
                let button = KeyButton(definition: key, palette: palette)
                button.addTarget(self, action: #selector(keyTouchDown(_:)), for: .touchDown)
                button.addTarget(
                    self,
                    action: #selector(hideKeyPreview),
                    for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit]
                )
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
                        action: #selector(handleStripLongPress(_:))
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
        bringSubviewToFront(keyPreview)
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
        kenteStripe.apply(palette: palette)
        keyPreview.apply(palette: palette)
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
                let variants = GaCharacters.popupVariants(
                    for: character,
                    uppercase: active,
                    allCaps: shiftState == .locked
                )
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
        if sender.definition.action == .character,
           activePopup == nil,
           !UIAccessibility.isVoiceOverRunning,
           let title = sender.title(for: .normal) {
            keyPreview.show(title, over: sender.frame, in: bounds)
            bringSubviewToFront(keyPreview)
        }
    }

    @objc private func hideKeyPreview() {
        keyPreview.hide()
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

    @objc private func handleStripLongPress(_ recognizer: UILongPressGestureRecognizer) {
        guard let button = recognizer.view as? KeyButton else { return }

        switch recognizer.state {
        case .began:
            guard activePopup == nil,
                  let popup = makeAccentPopup(for: button) else { return }
            keyPreview.hide()
            suppressedButtons.insert(ObjectIdentifier(button))
            addSubview(popup)
            activePopup = popup
            popup.animateIn()
            popup.selectedIndex = 0
            stripTouchStart = recognizer.location(in: self)
            selectionGenerator.prepare()
            playLongPressFeedback()
            let kind = GaCharacters.hasIntonations(button.definition.character ?? "")
                ? "Intonation choices" : "More letters"
            UIAccessibility.post(
                notification: .announcement,
                argument: "\(kind) for \(button.definition.character ?? "")"
            )

        case .changed:
            guard let popup = activePopup else { return }
            let previous = popup.selectedIndex
            updateStripSelection(popup, at: recognizer.location(in: self), source: button)
            if popup.selectedIndex != previous, popup.selectedIndex >= 0, hapticsEnabled {
                selectionGenerator.selectionChanged()
                selectionGenerator.prepare()
            }

        case .ended:
            guard let popup = activePopup else { return }
            updateStripSelection(popup, at: recognizer.location(in: self), source: button)
            if popup.variants.indices.contains(popup.selectedIndex) {
                input(popup.variants[popup.selectedIndex])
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

    /// Sliding left or right picks the nearest form, whether the finger is on
    /// the strip or still on the key. Dragging well away from both cancels.
    private func updateStripSelection(_ popup: AccentPopupView, at point: CGPoint, source: KeyButton) {
        let band = popup.frame.union(source.frame).insetBy(dx: -rowHeight, dy: -rowHeight * 0.6)
        guard band.contains(point) else {
            popup.selectedIndex = -1
            return
        }
        let wobble: CGFloat = 8
        if abs(point.x - stripTouchStart.x) < wobble, abs(point.y - stripTouchStart.y) < wobble * 2 {
            popup.selectedIndex = 0
            return
        }
        popup.selectedIndex = popup.nearestIndex(toX: convert(point, to: popup).x) ?? -1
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

        let variants = GaCharacters.popupVariants(
            for: base,
            uppercase: shiftState != .off,
            allCaps: shiftState == .locked
        )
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
            // The first (plain) form sits right above the key when it fits.
            max(source.midX - cellWidth / 2, edge),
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
        keyPreview.hide()
    }

    // MARK: - Accessibility actions

    @objc private func handleAccessibilityVariant(_ action: UIAccessibilityCustomAction) -> Bool {
        guard let text = accessibilityVariantsByName[action.name] else { return false }
        input(text)
        return true
    }
}
