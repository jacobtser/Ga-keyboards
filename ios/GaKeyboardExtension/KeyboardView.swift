import UIKit

protocol KeyboardViewDelegate: AnyObject {
    func keyboardInsert(_ text: String)
    func keyboardDeleteBackward()
    func keyboardDeleteWordBackward()
    func keyboardSpace()
    func keyboardReturn()
    func keyboardMoveCursor(by direction: Int)
    func keyboardReplaceTrailingVowel(with form: String)
    func keyboardDismiss()
    func keyboardSettingsChanged()
    func keyboardPlayClick()
    var keyboardHasFullAccess: Bool { get }
}

/// Everything the keyboard needs to know about the text field.
struct KeyboardContext: Equatable {
    var showsGlobe = true
    var field: FieldKind = .text
    var returnLabel = "return"
    var returnIsAction = false
    var returnEnabled = true
    var startsOnSymbols = false
}

/// The Gã keyboard: tone bar, keys, pop-up balloons and tone-mark strips.
///
/// Touches are tracked here for every finger, so fast two-thumb typing never
/// drops a key: when a new finger lands, the previous key is committed at
/// once, exactly like the system keyboard.
final class KeyboardView: UIView, UIInputViewAudioFeedback {

    weak var delegate: KeyboardViewDelegate?

    // MARK: State

    enum ShiftState { case off, oneShot, locked }

    private(set) var palette: KeyboardPalette
    private var themeMode: KeyboardThemeMode = .system
    private var context = KeyboardContext()
    private var page: KeyboardPage = .letters
    private var rows: [KeyRowDefinition] = []
    private var keys: [KeyCapView] = []
    private var shiftState: ShiftState = .off
    private var shiftSetByUser = false
    private var lastShiftTap: CFTimeInterval = 0
    private var autoCapitalize = false

    private let toneBar: ToneBarView
    private let popup: KeyPopupView
    private var settingsPanel: SettingsPanelView?
    private let globeButton = UIButton(type: .custom)
    private weak var globeKey: KeyCapView?

    private let tapFeedback = UIImpactFeedbackGenerator(style: .light)
    private let holdFeedback = UIImpactFeedbackGenerator(style: .medium)
    private var hapticsEnabled = true
    private var clicksEnabled = true

    // MARK: Touch tracking

    private enum TouchMode { case normal, accents, cursor }

    private final class Tracker {
        var key: KeyCapView
        let start: CGPoint
        var mode: TouchMode = .normal
        var timer: Timer?
        var cursorAnchorX: CGFloat = 0
        var accentsMoved = false
        init(key: KeyCapView, start: CGPoint) {
            self.key = key
            self.start = start
        }
    }

    private var trackers: [ObjectIdentifier: Tracker] = [:]
    private var deleteTimer: Timer?
    private var deleteRepeats = 0

    // MARK: Metrics

    private struct Metrics {
        let barHeight: CGFloat
        let keyHeight: CGFloat
        let rowGap: CGFloat
        let keyGap: CGFloat
        let sideInset: CGFloat
        let topInset: CGFloat
        let bottomInset: CGFloat
        let fontSize: CGFloat
        let showsPreview: Bool
    }

    private var isPad: Bool { traitCollection.userInterfaceIdiom == .pad }

    private var metrics: Metrics {
        if isPad {
            let wide = bounds.width > 900
            return Metrics(barHeight: 46, keyHeight: wide ? 62 : 56, rowGap: 9, keyGap: wide ? 12 : 10,
                           sideInset: 6, topInset: 8, bottomInset: 8, fontSize: 25, showsPreview: false)
        }
        if traitCollection.verticalSizeClass == .compact {
            return Metrics(barHeight: 34, keyHeight: 32, rowGap: 7, keyGap: 6,
                           sideInset: 3, topInset: 6, bottomInset: 3, fontSize: 21, showsPreview: true)
        }
        return Metrics(barHeight: 40, keyHeight: 42, rowGap: 11, keyGap: 6,
                       sideInset: 3, topInset: 8, bottomInset: 3, fontSize: 23, showsPreview: true)
    }

    func preferredHeight() -> CGFloat {
        let m = metrics
        let rowCount = CGFloat(max(rows.count, 4))
        return m.barHeight + m.topInset + rowCount * m.keyHeight + (rowCount - 1) * m.rowGap + m.bottomInset
    }

    // MARK: Init

    override init(frame: CGRect) {
        let initial = KeyboardThemes.palette(mode: .system, traitCollection: UITraitCollection.current)
        palette = initial
        toneBar = ToneBarView(palette: initial)
        popup = KeyPopupView(palette: initial)
        super.init(frame: frame)

        isMultipleTouchEnabled = true

        toneBar.onSelectForm = { [weak self] form in
            self?.feedback()
            self?.delegate?.keyboardReplaceTrailingVowel(with: form)
        }
        toneBar.onSettings = { [weak self] in self?.showSettings() }
        addSubview(toneBar)
        addSubview(popup)

        globeButton.accessibilityLabel = "Next keyboard"
        globeButton.addTarget(self, action: #selector(globeDown), for: .touchDown)
        globeButton.addTarget(self, action: #selector(globeUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])

        rebuildKeys()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    var enableInputClicksWhenVisible: Bool { true }

    /// Lets the controller wire the globe key to `handleInputModeList(from:with:)`,
    /// which gives the system behaviour: tap for the next keyboard, hold for the list.
    func configureGlobe(target: Any, action: Selector) {
        globeButton.addTarget(target, action: action, for: .allTouchEvents)
    }

    // MARK: Configuration

    func apply(theme: KeyboardThemeMode, clicks: Bool, haptics: Bool) {
        themeMode = theme
        clicksEnabled = clicks
        hapticsEnabled = haptics
        applyPalette()
    }

    func update(context newContext: KeyboardContext, resetPage: Bool) {
        if !resetPage, newContext == context { return }
        let layoutChanged = newContext.showsGlobe != context.showsGlobe || newContext.field != context.field
        context = newContext
        if resetPage {
            cancelAllTouches()
            page = newContext.startsOnSymbols ? .symbols : .letters
            shiftState = .off
            shiftSetByUser = false
            rebuildKeys()
        } else if layoutChanged {
            rebuildKeys()
        } else {
            refreshKeyContent()
        }
    }

    func setAutoCapitalize(_ caps: Bool) {
        autoCapitalize = caps
        guard page == .letters, shiftState != .locked, !shiftSetByUser else { return }
        let newState: ShiftState = caps ? .oneShot : .off
        if newState != shiftState {
            shiftState = newState
            refreshKeyContent()
        }
    }

    func showTrailingVowel(_ vowel: GaText.TrailingVowel?) {
        toneBar.show(vowel)
    }

    private func applyPalette() {
        palette = KeyboardThemes.palette(mode: themeMode, traitCollection: traitCollection)
        backgroundColor = palette.background
        toneBar.apply(palette: palette)
        popup.apply(palette: palette)
        settingsPanel?.apply(palette: palette)
        keys.forEach { $0.apply(palette: palette) }
        refreshKeyContent()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard let previous = previousTraitCollection else { return }
        if previous.userInterfaceStyle != traitCollection.userInterfaceStyle {
            applyPalette()
        }
        if previous.verticalSizeClass != traitCollection.verticalSizeClass
            || previous.userInterfaceIdiom != traitCollection.userInterfaceIdiom
            || previous.horizontalSizeClass != traitCollection.horizontalSizeClass {
            cancelAllTouches()
            rebuildKeys()
        }
    }

    // MARK: Keys

    private func rebuildKeys() {
        keys.forEach { $0.removeFromSuperview() }
        keys.removeAll()
        globeKey = nil
        globeButton.removeFromSuperview()

        rows = KeyboardLayouts.rows(for: page, showsGlobe: context.showsGlobe, isPad: isPad, field: context.field)
        for row in rows {
            for definition in row.keys {
                let key = KeyCapView(definition: definition, palette: palette)
                key.onAccessibilityActivate = { [weak self, weak key] in
                    guard let self = self, let key = key else { return }
                    self.activateForAccessibility(key)
                }
                insertSubview(key, belowSubview: popup)
                keys.append(key)
                if definition.action == .globe {
                    globeKey = key
                    globeButton.isAccessibilityElement = true
                    insertSubview(globeButton, belowSubview: popup)
                }
            }
        }
        if let panel = settingsPanel { bringSubviewToFront(panel) }
        refreshKeyContent()
        setNeedsLayout()
    }

    private func refreshKeyContent() {
        let shiftDisplay: KeyCapView.ShiftDisplay
        switch shiftState {
        case .off: shiftDisplay = .off
        case .oneShot: shiftDisplay = .on
        case .locked: shiftDisplay = .locked
        }
        let fontSize = metrics.fontSize
        for key in keys {
            key.setFontSize(fontSize)
            key.refreshContent(shift: shiftDisplay, returnLabel: context.returnLabel)
            if key.definition.action == .returnKey {
                key.setStyle(context.returnIsAction ? .accent : .function)
                key.isEnabled = context.returnEnabled
            }
            if key === globeKey {
                key.isAccessibilityElement = false
            }
            if let character = key.definition.character, GaCharacters.hasPopup(character) {
                key.accessibilityCustomActions = popupActions(for: character)
            }
        }
    }

    private func popupForms(for base: String) -> [String] {
        GaCharacters.popupVariants(for: base, uppercase: shiftState == .oneShot, allCaps: shiftState == .locked)
    }

    private func popupActions(for base: String) -> [UIAccessibilityCustomAction] {
        let forms = popupForms(for: base)
        let isVowel = GaCharacters.isVowel(base)
        var actions: [UIAccessibilityCustomAction] = []
        for (index, form) in forms.enumerated() {
            let name: String
            if isVowel, index < GaCharacters.formNames.count {
                name = "\(form), \(GaCharacters.formNames[index])"
            } else {
                name = form
            }
            let action = UIAccessibilityCustomAction(name: name) { [weak self] _ in
                self?.insertCharacter(form)
                return true
            }
            actions.append(action)
        }
        return actions
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let m = metrics
        toneBar.frame = CGRect(x: 0, y: 0, width: bounds.width, height: m.barHeight)
        popup.frame = bounds

        let contentWidth = bounds.width - m.sideInset * 2
        var y = m.barHeight + m.topInset
        var index = 0
        for row in rows {
            let rowWeight = row.keys.reduce(CGFloat(0)) { $0 + $1.weight } + row.inset * 2
            let rowUnit = contentWidth / max(rowWeight, 10)
            let rowWidth = rowWeight * rowUnit
            var x = m.sideInset + (contentWidth - rowWidth) / 2 + row.inset * rowUnit
            for definition in row.keys {
                let width = definition.weight * rowUnit
                if index < keys.count {
                    let frame = CGRect(x: x + m.keyGap / 2, y: y, width: width - m.keyGap, height: m.keyHeight)
                    keys[index].frame = frame
                    if keys[index] === globeKey {
                        globeButton.frame = frame.insetBy(dx: -m.keyGap / 2, dy: -m.rowGap / 2)
                    }
                }
                index += 1
                x += width
            }
            y += m.keyHeight + m.rowGap
        }

        if let panel = settingsPanel {
            panel.frame = bounds.insetBy(dx: 6, dy: 6)
        }
    }

    /// The key under a finger. Gaps between keys belong to the nearest key,
    /// so a touch never falls through.
    private func key(at point: CGPoint) -> KeyCapView? {
        let m = metrics
        guard point.y >= m.barHeight else { return nil }
        var best: KeyCapView?
        var bestDistance = CGFloat.greatestFiniteMagnitude
        for key in keys where key !== globeKey {
            let zone = key.frame.insetBy(dx: -m.keyGap / 2, dy: -m.rowGap / 2)
            if zone.contains(point) { return key }
            let dx = max(key.frame.minX - point.x, 0, point.x - key.frame.maxX)
            let dy = max(key.frame.minY - point.y, 0, point.y - key.frame.maxY)
            let distance = dx * dx + dy * dy
            if distance < bestDistance {
                bestDistance = distance
                best = key
            }
        }
        return best
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard settingsPanel == nil else { return }
        for touch in touches {
            let point = touch.location(in: self)
            guard let key = key(at: point) else { continue }

            // Rolling over: a new finger commits the letter still held down.
            let rolled = trackers.filter { _, other in
                guard other.mode == .normal else { return false }
                if case .character = other.key.definition.action { return true }
                return false
            }
            for (id, other) in rolled {
                commit(other)
                trackers[id] = nil
                finish(other)
            }

            let tracker = Tracker(key: key, start: point)
            trackers[ObjectIdentifier(touch)] = tracker
            begin(tracker, isSlide: false)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let tracker = trackers[ObjectIdentifier(touch)] else { continue }
            let point = touch.location(in: self)
            switch tracker.mode {
            case .accents:
                if !tracker.accentsMoved, abs(point.x - tracker.start.x) > 5 {
                    tracker.accentsMoved = true
                }
                if tracker.accentsMoved {
                    let before = popup.selectedIndex
                    popup.updateSelection(atX: point.x)
                    if popup.selectedIndex != before { selectionFeedback() }
                }
            case .cursor:
                moveCursor(tracker, to: point.x)
            case .normal:
                switch tracker.key.definition.action {
                case .space:
                    if abs(point.x - tracker.start.x) > 22 {
                        enterCursorMode(tracker, at: point.x)
                    }
                case .character:
                    if let newKey = key(at: point), newKey !== tracker.key, newKey.definition.character != nil {
                        tracker.timer?.invalidate()
                        tracker.timer = nil
                        tracker.key.isPressed = false
                        tracker.key.isCoveredByPopup = false
                        tracker.key = newKey
                        begin(tracker, isSlide: true)
                    }
                default:
                    break
                }
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let id = ObjectIdentifier(touch)
            guard let tracker = trackers[id] else { continue }
            switch tracker.mode {
            case .accents:
                if let text = popup.selectedText { insertCharacter(text) }
            case .cursor:
                break
            case .normal:
                commit(tracker)
            }
            trackers[id] = nil
            finish(tracker)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let id = ObjectIdentifier(touch)
            guard let tracker = trackers[id] else { continue }
            trackers[id] = nil
            finish(tracker)
        }
    }

    private func cancelAllTouches() {
        let all = Array(trackers.values)
        trackers.removeAll()
        all.forEach { finish($0) }
        stopDeleteRepeat()
        popup.hide()
    }

    private func begin(_ tracker: Tracker, isSlide: Bool) {
        let key = tracker.key
        if !isSlide { feedback() }

        switch key.definition.action {
        case let .character(value):
            if metrics.showsPreview {
                key.isCoveredByPopup = true
                popup.showPreview(displayText(value), keyFrame: key.frame)
            } else {
                key.isPressed = true
            }
            if GaCharacters.hasPopup(value) {
                tracker.timer = Timer.scheduledTimer(withTimeInterval: 0.36, repeats: false) { [weak self, weak tracker] _ in
                    guard let self = self, let tracker = tracker else { return }
                    self.enterAccentMode(tracker)
                }
            }
        case .delete:
            key.isPressed = true
            delegate?.keyboardDeleteBackward()
            startDeleteRepeat()
        case .shift:
            handleShiftDown()
            key.isPressed = true
        case .space:
            key.isPressed = true
            tracker.timer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self, weak tracker] _ in
                guard let self = self, let tracker = tracker, tracker.mode == .normal else { return }
                self.enterCursorMode(tracker, at: tracker.start.x)
            }
        case .returnKey:
            if context.returnEnabled { key.isPressed = true }
        case .page, .dismiss, .globe:
            key.isPressed = true
        }
    }

    private func commit(_ tracker: Tracker) {
        let key = tracker.key
        switch key.definition.action {
        case let .character(value):
            insertCharacter(displayText(value))
            if page != .letters, value == "'" || value == "’" {
                setPage(.letters)
            }
        case .space:
            delegate?.keyboardSpace()
            if page != .letters { setPage(.letters) }
        case .returnKey:
            guard context.returnEnabled else { return }
            delegate?.keyboardReturn()
            if page != .letters { setPage(.letters) }
        case let .page(target):
            setPage(target)
        case .dismiss:
            delegate?.keyboardDismiss()
        case .shift, .delete, .globe:
            break
        }
    }

    private func finish(_ tracker: Tracker) {
        tracker.timer?.invalidate()
        tracker.timer = nil
        tracker.key.isPressed = false
        tracker.key.isCoveredByPopup = false
        if tracker.key.definition.action == .delete { stopDeleteRepeat() }
        if tracker.mode == .cursor { keys.forEach { $0.isDimmed = false } }
        let popupStillNeeded = trackers.values.contains { $0.key.isCoveredByPopup }
        if !popupStillNeeded { popup.hide() }
    }

    // MARK: Accents

    private func enterAccentMode(_ tracker: Tracker) {
        guard tracker.mode == .normal, let base = tracker.key.definition.character else { return }
        tracker.mode = .accents
        let forms = popupForms(for: base)
        tracker.key.isCoveredByPopup = true
        popup.showAccents(forms, keyFrame: tracker.key.frame)
        if hapticsEnabled { holdFeedback.impactOccurred() }
    }

    private func selectionFeedback() {
        guard hapticsEnabled else { return }
        tapFeedback.impactOccurred(intensity: 0.5)
    }

    // MARK: Cursor movement on the space bar

    private func enterCursorMode(_ tracker: Tracker, at x: CGFloat) {
        guard tracker.mode == .normal else { return }
        tracker.timer?.invalidate()
        tracker.timer = nil
        tracker.mode = .cursor
        tracker.cursorAnchorX = x
        keys.forEach { $0.isDimmed = true }
        if hapticsEnabled { holdFeedback.impactOccurred() }
    }

    private func moveCursor(_ tracker: Tracker, to x: CGFloat) {
        let step: CGFloat = isPad ? 12 : 9
        var delta = x - tracker.cursorAnchorX
        while abs(delta) >= step {
            let direction = delta > 0 ? 1 : -1
            delegate?.keyboardMoveCursor(by: direction)
            tracker.cursorAnchorX += CGFloat(direction) * step
            delta = x - tracker.cursorAnchorX
        }
    }

    // MARK: Delete

    private func startDeleteRepeat() {
        stopDeleteRepeat()
        deleteRepeats = 0
        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.42, repeats: false) { [weak self] _ in
            self?.deleteTick()
        }
    }

    private func deleteTick() {
        deleteRepeats += 1
        if deleteRepeats > 14 {
            delegate?.keyboardDeleteWordBackward()
        } else {
            delegate?.keyboardDeleteBackward()
        }
        if hapticsEnabled { tapFeedback.impactOccurred(intensity: 0.4) }
        let interval: TimeInterval = deleteRepeats > 14 ? 0.2 : 0.085
        deleteTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { [weak self] _ in
            self?.deleteTick()
        }
    }

    private func stopDeleteRepeat() {
        deleteTimer?.invalidate()
        deleteTimer = nil
    }

    // MARK: Shift and pages

    private func displayText(_ value: String) -> String {
        shiftState == .off ? value : GaCharacters.uppercase(value)
    }

    private func insertCharacter(_ text: String) {
        delegate?.keyboardInsert(text)
        if shiftState == .oneShot {
            shiftState = .off
            shiftSetByUser = false
            refreshKeyContent()
        }
    }

    private func handleShiftDown() {
        let now = CACurrentMediaTime()
        switch shiftState {
        case .locked:
            shiftState = .off
        case .oneShot:
            shiftState = now - lastShiftTap < 0.32 ? .locked : .off
        case .off:
            shiftState = .oneShot
        }
        shiftSetByUser = true
        lastShiftTap = now
        refreshKeyContent()
    }

    private func setPage(_ newPage: KeyboardPage) {
        guard newPage != page else { return }
        page = newPage
        shiftState = (newPage == .letters && autoCapitalize) ? .oneShot : .off
        shiftSetByUser = false
        rebuildKeys()
    }

    // MARK: Globe

    @objc private func globeDown() {
        globeKey?.isPressed = true
        feedback()
    }

    @objc private func globeUp() {
        globeKey?.isPressed = false
    }

    // MARK: Feedback

    private func feedback() {
        if clicksEnabled { delegate?.keyboardPlayClick() }
        if hapticsEnabled, delegate?.keyboardHasFullAccess == true {
            tapFeedback.impactOccurred()
            tapFeedback.prepare()
        }
    }

    // MARK: VoiceOver

    private func activateForAccessibility(_ key: KeyCapView) {
        switch key.definition.action {
        case let .character(value):
            insertCharacter(displayText(value))
        case .delete:
            delegate?.keyboardDeleteBackward()
        case .shift:
            handleShiftDown()
        case .space:
            delegate?.keyboardSpace()
        case .returnKey:
            if context.returnEnabled { delegate?.keyboardReturn() }
        case let .page(target):
            setPage(target)
        case .dismiss:
            delegate?.keyboardDismiss()
        case .globe:
            break
        }
    }

    // MARK: Settings

    private func showSettings() {
        guard settingsPanel == nil else { return }
        cancelAllTouches()
        let panel = SettingsPanelView(palette: palette, hasFullAccess: delegate?.keyboardHasFullAccess ?? false)
        panel.onDone = { [weak self] in self?.hideSettings() }
        panel.onChange = { [weak self] in self?.delegate?.keyboardSettingsChanged() }
        panel.alpha = 0
        addSubview(panel)
        settingsPanel = panel
        setNeedsLayout()
        layoutIfNeeded()
        UIView.animate(withDuration: 0.18) { panel.alpha = 1 }
        UIAccessibility.post(notification: .screenChanged, argument: panel)
    }

    private func hideSettings() {
        guard let panel = settingsPanel else { return }
        settingsPanel = nil
        UIView.animate(withDuration: 0.15, animations: { panel.alpha = 0 }, completion: { _ in
            panel.removeFromSuperview()
        })
        UIAccessibility.post(notification: .screenChanged, argument: nil)
    }
}
