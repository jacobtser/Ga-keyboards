import UIKit

/// The long-press strip: one raised card holding every form of a letter (tone
/// and nasal forms, Ga digraphs, Latin fallbacks). The form under the finger
/// is filled with the accent colour.
final class AccentPopupView: UIView {

    static let cornerRadius: CGFloat = 14

    let variants: [String]

    /// Index of the highlighted form, or -1 for none.
    var selectedIndex: Int = -1 {
        didSet {
            guard selectedIndex != oldValue else { return }
            updateSelection()
        }
    }

    private let labels: [UILabel]
    private var palette: KeyboardPalette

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
        self.palette = palette
        self.labels = variants.enumerated().map { index, variant in
            let label = UILabel(frame: CGRect(
                x: padding + CGFloat(index) * (cellWidth + gap),
                y: padding,
                width: cellWidth,
                height: cellHeight
            ))
            label.text = variant
            label.font = font
            label.textAlignment = .center
            label.layer.cornerRadius = KeyButton.cornerRadius
            label.layer.cornerCurve = .continuous
            label.layer.masksToBounds = true
            label.isAccessibilityElement = false
            return label
        }

        super.init(frame: frame)
        isUserInteractionEnabled = false
        layer.cornerRadius = Self.cornerRadius
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.shadowOffset = CGSize(width: 0, height: 3)
        layer.shadowRadius = 6
        layer.shadowOpacity = 1
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: Self.cornerRadius).cgPath
        labels.forEach { addSubview($0) }
        updateSelection()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// The form closest to `x` (in this view's coordinates). Sliding left or
    /// right picks a form even when the finger is still on the key below.
    func nearestIndex(toX x: CGFloat) -> Int? {
        labels.enumerated().min { abs($0.element.frame.midX - x) < abs($1.element.frame.midX - x) }?.offset
    }

    func apply(palette: KeyboardPalette) {
        self.palette = palette
        updateSelection()
    }

    /// Fades and scales the strip in from the key it belongs to.
    func animateIn() {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        alpha = 0
        transform = CGAffineTransform(scaleX: 0.92, y: 0.92)
        UIView.animate(withDuration: 0.14, delay: 0, options: [.curveEaseOut, .allowUserInteraction]) {
            self.alpha = 1
            self.transform = .identity
        }
    }

    private func updateSelection() {
        backgroundColor = palette.popupBackground
        layer.borderColor = palette.popupBorder.cgColor
        layer.shadowColor = palette.popupShadow.cgColor
        for (index, label) in labels.enumerated() {
            let selected = index == selectedIndex
            label.backgroundColor = selected ? palette.accent : .clear
            label.textColor = selected ? palette.onAccent : palette.keyText
        }
    }
}
