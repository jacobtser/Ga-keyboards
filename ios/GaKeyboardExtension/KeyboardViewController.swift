import UIKit

final class KeyboardViewController: UIInputViewController {

    private var keyboardView: KeyboardView!
    private var heightConstraint: NSLayoutConstraint?
    private let settings = KeyboardSettings.shared
    private var lastSpaceTime: CFTimeInterval = 0
    private var hasAppeared = false
    private var lastNeedsGlobe: Bool?

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        GaFont.registerBundledFont()
        primaryLanguage = "gaa"
        inputView?.allowsSelfSizing = true

        keyboardView = KeyboardView(frame: view.bounds)
        keyboardView.translatesAutoresizingMaskIntoConstraints = false
        keyboardView.delegate = self
        keyboardView.configureGlobe(target: self, action: #selector(handleInputModeList(from:with:)))
        view.addSubview(keyboardView)

        NSLayoutConstraint.activate([
            keyboardView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            keyboardView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            keyboardView.topAnchor.constraint(equalTo: view.topAnchor),
            keyboardView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let height = view.heightAnchor.constraint(equalToConstant: keyboardView.preferredHeight())
        height.priority = UILayoutPriority(999)
        height.isActive = true
        heightConstraint = height

        applySettings()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        applySettings()
        refreshContext(resetPage: true)
        hasAppeared = true
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        updateHeight()
        if hasAppeared, keyboardView != nil, lastNeedsGlobe != needsInputModeSwitchKey {
            refreshContext(resetPage: false)
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateHeight()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        refreshContext(resetPage: false)
    }

    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        refreshTextState()
    }

    private func updateHeight() {
        guard let constraint = heightConstraint, keyboardView != nil else { return }
        let target = keyboardView.preferredHeight()
        if abs(constraint.constant - target) > 0.5 {
            constraint.constant = target
        }
    }

    private func applySettings() {
        keyboardView.apply(theme: settings.theme, clicks: settings.keyClicks, haptics: settings.haptics)
    }

    // MARK: Text field context

    private func refreshContext(resetPage: Bool) {
        let proxy = textDocumentProxy
        var context = KeyboardContext()
        context.showsGlobe = needsInputModeSwitchKey
        lastNeedsGlobe = context.showsGlobe

        switch proxy.keyboardType ?? .default {
        case .emailAddress:
            context.field = .email
        case .URL, .webSearch:
            context.field = .url
        case .numberPad, .phonePad, .decimalPad, .asciiCapableNumberPad, .numbersAndPunctuation:
            context.startsOnSymbols = true
        default:
            break
        }

        let returnType = proxy.returnKeyType ?? .default
        context.returnLabel = Self.label(for: returnType)
        context.returnIsAction = Self.isActionReturn(returnType)

        if proxy.enablesReturnKeyAutomatically == true {
            let hasText = !(proxy.documentContextBeforeInput ?? "").isEmpty
                || !(proxy.documentContextAfterInput ?? "").isEmpty
            context.returnEnabled = hasText
        }

        keyboardView.update(context: context, resetPage: resetPage)
        refreshTextState()
    }

    /// Shift and the tone bar follow the text before the cursor.
    private func refreshTextState() {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        keyboardView.setAutoCapitalize(GaText.shouldCapitalize(before: before, mode: capitalizationMode))
        keyboardView.showTrailingVowel(GaText.trailingVowel(in: before))
    }

    private var capitalizationMode: GaText.CapitalizationMode {
        guard settings.autoCapitals else { return .none }
        switch textDocumentProxy.autocapitalizationType ?? .sentences {
        case .none: return .none
        case .words: return .words
        case .sentences: return .sentences
        case .allCharacters: return .allCharacters
        @unknown default: return .sentences
        }
    }

    private static func label(for type: UIReturnKeyType) -> String {
        switch type {
        case .go: return "go"
        case .google, .search, .yahoo: return "search"
        case .join: return "join"
        case .next: return "next"
        case .route: return "route"
        case .send: return "send"
        case .done: return "done"
        case .emergencyCall: return "call"
        case .continue: return "continue"
        case .default: return "return"
        @unknown default: return "return"
        }
    }

    private static func isActionReturn(_ type: UIReturnKeyType) -> Bool {
        switch type {
        case .go, .google, .search, .yahoo, .join, .route, .send, .done, .emergencyCall:
            return true
        default:
            return false
        }
    }
}

// MARK: - Keyboard actions

extension KeyboardViewController: KeyboardViewDelegate {

    var keyboardHasFullAccess: Bool { hasFullAccess }

    func keyboardInsert(_ text: String) {
        textDocumentProxy.insertText(text)
        lastSpaceTime = 0
        refreshAfterEdit()
    }

    func keyboardDeleteBackward() {
        textDocumentProxy.deleteBackward()
        lastSpaceTime = 0
        refreshAfterEdit()
    }

    func keyboardDeleteWordBackward() {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let count = GaText.wordDeletionCount(before: before)
        for _ in 0..<count { textDocumentProxy.deleteBackward() }
        lastSpaceTime = 0
        refreshAfterEdit()
    }

    func keyboardSpace() {
        let now = CACurrentMediaTime()
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        if settings.doubleSpacePeriod,
           now - lastSpaceTime < 0.4,
           GaText.canInsertDoubleSpacePeriod(before: before) {
            textDocumentProxy.deleteBackward()
            textDocumentProxy.insertText(". ")
            lastSpaceTime = 0
        } else {
            textDocumentProxy.insertText(" ")
            lastSpaceTime = now
        }
        refreshAfterEdit()
    }

    func keyboardReturn() {
        textDocumentProxy.insertText("\n")
        lastSpaceTime = 0
        refreshAfterEdit()
    }

    func keyboardMoveCursor(by direction: Int) {
        let proxy = textDocumentProxy
        let length: Int
        if direction < 0 {
            guard let last = proxy.documentContextBeforeInput?.last else { return }
            length = String(last).utf16.count
        } else {
            guard let next = proxy.documentContextAfterInput?.first else { return }
            length = String(next).utf16.count
        }
        proxy.adjustTextPosition(byCharacterOffset: direction * length)
    }

    func keyboardReplaceTrailingVowel(with form: String) {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        guard let current = GaText.trailingVowel(in: before), current.text != form else { return }
        textDocumentProxy.deleteBackward()
        textDocumentProxy.insertText(form)
        refreshAfterEdit()
    }

    func keyboardDismiss() {
        dismissKeyboard()
    }

    func keyboardSettingsChanged() {
        applySettings()
        refreshTextState()
    }

    func keyboardPlayClick() {
        UIDevice.current.playInputClick()
    }

    private func refreshAfterEdit() {
        refreshTextState()
        let proxy = textDocumentProxy
        if proxy.enablesReturnKeyAutomatically == true {
            refreshContext(resetPage: false)
        }
    }
}
