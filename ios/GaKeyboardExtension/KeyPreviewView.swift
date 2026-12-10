import UIKit

/// The enlarged letter shown above a key while it is pressed, so the typist
/// can see which letter (and which accent) is under the finger.
final class KeyPreviewView: UIView {

    private let label = UILabel()
    private var palette: KeyboardPalette

    init(palette: KeyboardPalette) {
        self.palette = palette
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        layer.cornerRadius = KeyButton.cornerRadius + 3
        layer.cornerCurve = .continuous
        layer.shadowOffset = CGSize(width: 0, height: 2)
        layer.shadowRadius = 5
        layer.shadowOpacity = 1
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.5
        label.font = GaFont.uiFont(ofSize: 32)
        addSubview(label)
        apply(palette: palette)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds.insetBy(dx: 4, dy: 2)
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: layer.cornerRadius).cgPath
    }

    func apply(palette: KeyboardPalette) {
        self.palette = palette
        backgroundColor = palette.popupBackground
        layer.borderWidth = palette.isDark ? 1 : 0
        layer.borderColor = palette.popupBorder.cgColor
        layer.shadowColor = palette.popupShadow.cgColor
        label.textColor = palette.keyText
    }

    /// Shows `text` above `keyFrame`. On the top row there is no room above
    /// the key inside the keyboard, so the preview grows over the key instead.
    func show(_ text: String, over keyFrame: CGRect, in container: CGRect) {
        label.text = text
        let width = min(container.width - 4, keyFrame.width + 16)
        let height = keyFrame.height * 1.12
        var origin = CGPoint(x: keyFrame.midX - width / 2, y: keyFrame.minY - height - 4)
        if origin.y < container.minY + 1 {
            origin.y = max(container.minY + 1, keyFrame.midY - height / 2 - 6)
        }
        origin.x = min(max(container.minX + 2, origin.x), container.maxX - width - 2)
        frame = CGRect(origin: origin, size: CGSize(width: width, height: height))
        isHidden = false
    }

    func hide() {
        isHidden = true
    }
}
