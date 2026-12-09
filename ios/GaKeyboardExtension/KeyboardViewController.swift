import UIKit

final class KeyboardViewController: UIInputViewController, UIInputViewAudioFeedback {

    private var keyboardView: KeyboardView!
    private var heightConstraint: NSLayoutConstraint?
    private var lastKeyWasSpace = false
    private var lastSpaceTime: CFTimeInterval = 0

    override func viewDidLoad() {
        super.viewDidLoad()

        GaFont.registerBundledFont()
        SharedSettings.registerDefaults()
        primaryLanguage = "gaa" // ISO 639-3 for Ga ("ga" would be Irish)

        keyboardView = KeyboardView(frame: .zero)
        keyboardView.translatesAutoresizingMaskIntoConstraints = false
        keyboardView.delegate = self
        keyboardView.inputModeController = self
        view.addSubview(keyboardView)

        NSLayoutConstraint.activate([
            keyboardView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            keyboardView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            keyboardView.topAnchor.constraint(equalTo: view.topAnchor),
            keyboardView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let height = keyboardView.preferredHeight(bottomInset: 0)
        let constraint = view.heightAnchor.constraint(equalToConstant: height)
        constraint.priority = UILayoutPriority(999)
        constraint.isActive = true
        heightConstraint = constraint

        loadSettings()
        updateShiftState()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadSettings()
        keyboardView.beginInput(startPage: initialPage, showsGlobe: needsInputModeSwitchKey)
        keyboardView.setReturnLabel(returnLabel)
        updateHeightIfNeeded()
        updateShiftState()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateHeightIfNeeded()
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        updateHeightIfNeeded()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard previousTraitCollection?.userInterfaceStyle != traitCollection.userInterfaceStyle else {
            return
        }
        updateHeightIfNeeded()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        updateShiftState()
    }

    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        updateShiftState()
    }

    var enableInputClicksWhenVisible: Bool {
        true
    }

    // MARK: - Settings

    private func loadSettings() {
        let defaults = SharedSettings.defaults
        let theme = KeyboardThemeMode(
            rawValue: defaults.integer(forKey: SharedSettings.Key.themeMode)
        ) ?? .system

        keyboardView.applySettings(
            themeMode: theme,
            sound: defaults.bool(forKey: SharedSettings.Key.soundEnabled),
            haptics: defaults.bool(forKey: SharedSettings.Key.hapticsEnabled)
        )
    }

    private func updateHeightIfNeeded() {
        guard let constraint = heightConstraint else { return }
        let target = keyboardView.preferredHeight(bottomInset: view.safeAreaInsets.bottom)
        if abs(constraint.constant - target) > 0.5 {
            constraint.constant = target
        }
    }

    // MARK: - Shift and return

    private var shouldAutoShift: Bool {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        switch textDocumentProxy.autocapitalizationType ?? .sentences {
        case .none:
            return false
        case .allCharacters:
            return true
        case .words:
            return before.last.map { $0.isWhitespace } ?? true
        case .sentences:
            break
        @unknown default:
            break
        }
        if before.isEmpty { return true }
        if before.hasSuffix("\n") { return true }

        let sentenceEnd = #"[.!?]["')\]]?\s$"#
        return before.range(of: sentenceEnd, options: .regularExpression) != nil
    }

    /// "word␣" → a second space becomes ". "; not after punctuation or spaces.
    private func endsWordThenSpace(_ text: String) -> Bool {
        guard text.hasSuffix(" "), let previous = text.dropLast().last else { return false }
        return previous.isLetter || previous.isNumber
    }

    private var allowsDoubleSpacePeriod: Bool {
        if textDocumentProxy.isSecureTextEntry == true { return false }
        switch textDocumentProxy.keyboardType ?? .default {
        case .emailAddress, .URL, .webSearch, .twitter: return false
        default: return true
        }
    }

    private var initialPage: KeyboardPage {
        switch textDocumentProxy.keyboardType ?? .default {
        case .numberPad, .decimalPad, .numbersAndPunctuation, .phonePad, .asciiCapableNumberPad:
            return .symbols
        default:
            return .letters
        }
    }

    private func updateShiftState() {
        keyboardView.setAutoShift(shouldAutoShift)
    }

    private var returnLabel: String {
        let type = (textDocumentProxy.returnKeyType as? UIReturnKeyType) ?? .default
        switch type {
        case .go:
            return "go"
        case .search, .google, .yahoo:
            return "search"
        case .send:
            return "send"
        case .next:
            return "next"
        case .done:
            return "done"
        case .continue:
            return "continue"
        case .join:
            return "join"
        case .route:
            return "route"
        case .emergencyCall:
            return "call"
        case .default:
            return "return"
        @unknown default:
            return "return"
        }
    }
}

// MARK: - Keyboard delegate

extension KeyboardViewController: KeyboardViewDelegate {

    func keyboardView(_ keyboardView: KeyboardView, didInput text: String) {
        textDocumentProxy.insertText(text)
        lastKeyWasSpace = false
        updateShiftState()
    }

    func keyboardViewDidDelete(_ keyboardView: KeyboardView) {
        textDocumentProxy.deleteBackward()
        lastKeyWasSpace = false
        updateShiftState()
    }

    func keyboardViewDidSpace(_ keyboardView: KeyboardView) {
        let now = CACurrentMediaTime()
        let before = textDocumentProxy.documentContextBeforeInput ?? ""

        if lastKeyWasSpace,
           now - lastSpaceTime <= 0.45,
           allowsDoubleSpacePeriod,
           endsWordThenSpace(before) {
            textDocumentProxy.deleteBackward()
            textDocumentProxy.insertText(". ")
            lastKeyWasSpace = false
        } else {
            textDocumentProxy.insertText(" ")
            lastKeyWasSpace = true
        }

        lastSpaceTime = now
        updateShiftState()
    }

    func keyboardViewDidReturn(_ keyboardView: KeyboardView) {
        textDocumentProxy.insertText("\n")
        lastKeyWasSpace = false
        updateShiftState()
    }

    func keyboardViewDidGlobe(_ keyboardView: KeyboardView) {
        advanceToNextInputMode()
    }

    func keyboardViewDidMic(_ keyboardView: KeyboardView) {
        keyboardView.showNotice(
            "Voice input isn't available in iOS keyboard extensions. "
            + "Dictate with the system keyboard, then switch back to Ga Keyboard."
        )
    }
}
