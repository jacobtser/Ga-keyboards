import UIKit

/// Settings shown inside the keyboard, so they work in every install
/// (including sideloaded and free-signed ones) without Full Access.
final class SettingsPanelView: UIView {

    var onDone: (() -> Void)?
    var onChange: (() -> Void)?

    private let settings = KeyboardSettings.shared
    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private let titleLabel = UILabel()
    private let doneButton = UIButton(type: .system)
    private let themeControl = UISegmentedControl(items: KeyboardThemeMode.allCases.map { $0.title })
    private var rowLabels: [UILabel] = []
    private let noteLabel = UILabel()
    private var palette: KeyboardPalette

    private let clicksSwitch = UISwitch()
    private let hapticsSwitch = UISwitch()
    private let capitalsSwitch = UISwitch()
    private let periodSwitch = UISwitch()

    init(palette: KeyboardPalette, hasFullAccess: Bool) {
        self.palette = palette
        super.init(frame: .zero)

        layer.cornerRadius = 12
        layer.cornerCurve = .continuous
        clipsToBounds = true

        titleLabel.text = "Gã Keyboard"
        titleLabel.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        titleLabel.accessibilityTraits = .header

        doneButton.setTitle("Done", for: .normal)
        doneButton.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        doneButton.addTarget(self, action: #selector(doneTapped), for: .touchUpInside)

        let header = UIStackView(arrangedSubviews: [titleLabel, UIView(), doneButton])
        header.axis = .horizontal
        header.alignment = .center

        themeControl.selectedSegmentIndex = settings.theme.rawValue
        themeControl.addTarget(self, action: #selector(themeChanged), for: .valueChanged)
        themeControl.accessibilityLabel = "Theme"

        clicksSwitch.isOn = settings.keyClicks
        hapticsSwitch.isOn = settings.haptics
        capitalsSwitch.isOn = settings.autoCapitals
        periodSwitch.isOn = settings.doubleSpacePeriod
        for control in [clicksSwitch, hapticsSwitch, capitalsSwitch, periodSwitch] {
            control.addTarget(self, action: #selector(switchChanged), for: .valueChanged)
        }

        noteLabel.numberOfLines = 0
        noteLabel.font = UIFont.systemFont(ofSize: 12)
        noteLabel.text = hasFullAccess
            ? "Your typing stays on this device. Nothing is sent or stored."
            : "Key clicks and haptics need Allow Full Access (Settings > General > Keyboard > Keyboards > Gã). Typing works without it, and nothing you type leaves the device."

        stack.axis = .vertical
        stack.spacing = 10
        stack.isLayoutMarginsRelativeArrangement = true
        stack.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 10, leading: 14, bottom: 14, trailing: 14)
        stack.addArrangedSubview(header)
        stack.addArrangedSubview(themeControl)
        stack.addArrangedSubview(row("Key clicks", clicksSwitch))
        stack.addArrangedSubview(row("Haptics", hapticsSwitch))
        stack.addArrangedSubview(row("Capital at start of sentence", capitalsSwitch))
        stack.addArrangedSubview(row("Double space for full stop", periodSwitch))
        stack.addArrangedSubview(noteLabel)

        scrollView.alwaysBounceVertical = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scrollView)
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor)
        ])

        apply(palette: palette)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    private func row(_ title: String, _ control: UISwitch) -> UIView {
        let label = UILabel()
        label.text = title
        label.font = UIFont.systemFont(ofSize: 15)
        label.numberOfLines = 2
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.8
        rowLabels.append(label)
        control.accessibilityLabel = title
        let row = UIStackView(arrangedSubviews: [label, control])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        return row
    }

    func apply(palette: KeyboardPalette) {
        self.palette = palette
        backgroundColor = palette.isDark
            ? palette.functionKey.withAlphaComponent(0.98)
            : UIColor(white: 0.97, alpha: 0.98)
        titleLabel.textColor = palette.keyText
        rowLabels.forEach { $0.textColor = palette.keyText }
        noteLabel.textColor = palette.secondaryText
        doneButton.tintColor = palette.accent
        themeControl.selectedSegmentTintColor = palette.accent
        themeControl.setTitleTextAttributes([.foregroundColor: palette.accentText], for: .selected)
        themeControl.setTitleTextAttributes([.foregroundColor: palette.keyText], for: .normal)
        for control in [clicksSwitch, hapticsSwitch, capitalsSwitch, periodSwitch] {
            control.onTintColor = palette.accent
        }
        overrideUserInterfaceStyle = palette.isDark ? .dark : .light
    }

    @objc private func themeChanged() {
        settings.theme = KeyboardThemeMode(rawValue: themeControl.selectedSegmentIndex) ?? .system
        onChange?()
    }

    @objc private func switchChanged() {
        settings.keyClicks = clicksSwitch.isOn
        settings.haptics = hapticsSwitch.isOn
        settings.autoCapitals = capitalsSwitch.isOn
        settings.doubleSpacePeriod = periodSwitch.isOn
        onChange?()
    }

    @objc private func doneTapped() {
        onDone?()
    }
}
