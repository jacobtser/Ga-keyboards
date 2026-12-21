import UIKit

/// Draws the iOS-style balloon above a pressed key, and the tone-mark strip
/// that opens when a vowel is held. It never receives touches; the keyboard
/// view tells it where the finger is.
final class KeyPopupView: UIView {

    private enum Content {
        case none
        case preview(String)
        case accents([String])
    }

    private var content: Content = .none
    private var keyFrame: CGRect = .zero
    private var bubbleFrame: CGRect = .zero
    private var cellWidth: CGFloat = 0
    private let bubblePadding: CGFloat = 5
    private var palette: KeyboardPalette
    private(set) var selectedIndex = 0

    var isShowing: Bool {
        if case .none = content { return false }
        return true
    }

    var isShowingAccents: Bool {
        if case .accents = content { return true }
        return false
    }

    var selectedText: String? {
        if case let .accents(forms) = content, forms.indices.contains(selectedIndex) {
            return forms[selectedIndex]
        }
        return nil
    }

    init(palette: KeyboardPalette) {
        self.palette = palette
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isOpaque = false
        backgroundColor = .clear
        contentMode = .redraw
        isAccessibilityElement = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func apply(palette: KeyboardPalette) {
        self.palette = palette
        setNeedsDisplay()
    }

    // MARK: Showing

    func showPreview(_ text: String, keyFrame: CGRect) {
        self.keyFrame = keyFrame
        let expand = min(12, keyFrame.width * 0.36)
        let width = keyFrame.width + expand * 2
        bubbleFrame = clampedBubble(width: width, keyFrame: keyFrame, centerX: keyFrame.midX)
        content = .preview(text)
        setNeedsDisplay()
    }

    func showAccents(_ forms: [String], keyFrame: CGRect) {
        self.keyFrame = keyFrame
        let font = accentFont(for: keyFrame)
        let widest = forms.map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        cellWidth = max(keyFrame.width + 2, 32, widest + 14)
        let width = cellWidth * CGFloat(forms.count) + bubblePadding * 2
        // Put the first (plain) form over the key, like the system keyboard.
        let firstCenter = keyFrame.midX
        let centerX = firstCenter - cellWidth / 2 - bubblePadding + width / 2
        bubbleFrame = clampedBubble(width: width, keyFrame: keyFrame, centerX: centerX)
        selectedIndex = 0
        content = .accents(forms)
        setNeedsDisplay()
        UIAccessibility.post(notification: .announcement, argument: forms.joined(separator: ", "))
    }

    func updateSelection(atX x: CGFloat) {
        guard case let .accents(forms) = content, !forms.isEmpty else { return }
        let position = (x - bubbleFrame.minX - bubblePadding) / cellWidth
        let index = min(max(Int(position.rounded(.down)), 0), forms.count - 1)
        if index != selectedIndex {
            selectedIndex = index
            setNeedsDisplay()
        }
    }

    func hide() {
        guard isShowing else { return }
        content = .none
        setNeedsDisplay()
    }

    private func clampedBubble(width: CGFloat, keyFrame: CGRect, centerX: CGFloat) -> CGRect {
        let neck: CGFloat = 6
        let desiredHeight = keyFrame.height * 1.12
        let top = max(1, keyFrame.minY - neck - desiredHeight)
        let height = max(keyFrame.minY - neck - top, keyFrame.height * 0.8)
        var x = centerX - width / 2
        x = min(max(x, 2), bounds.width - width - 2)
        return CGRect(x: x, y: top, width: width, height: height)
    }

    // MARK: Drawing

    override func draw(_ rect: CGRect) {
        guard isShowing, let context = UIGraphicsGetCurrentContext() else { return }

        let path = balloonPath(key: keyFrame, bubble: bubbleFrame)
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: 1.5), blur: 5, color: UIColor.black.withAlphaComponent(0.32).cgColor)
        palette.popup.setFill()
        path.fill()
        context.restoreGState()
        palette.popupBorder.setStroke()
        path.lineWidth = 0.5
        path.stroke()

        switch content {
        case .none:
            break
        case let .preview(text):
            let font = UIFont.systemFont(ofSize: min(36, keyFrame.height * 0.86), weight: .regular)
            drawCentered(text, in: bubbleFrame, font: font, color: palette.keyText)
        case let .accents(forms):
            let font = accentFont(for: keyFrame)
            for (index, form) in forms.enumerated() {
                let cell = CGRect(
                    x: bubbleFrame.minX + bubblePadding + CGFloat(index) * cellWidth,
                    y: bubbleFrame.minY + bubblePadding,
                    width: cellWidth,
                    height: bubbleFrame.height - bubblePadding * 2
                )
                var color = palette.keyText
                if index == selectedIndex {
                    let highlight = UIBezierPath(roundedRect: cell.insetBy(dx: 1, dy: 1), cornerRadius: 6)
                    palette.accent.setFill()
                    highlight.fill()
                    color = palette.accentText
                }
                drawCentered(form, in: cell, font: font, color: color)
            }
        }
    }

    private func accentFont(for keyFrame: CGRect) -> UIFont {
        GaFont.uiFont(ofSize: min(26, keyFrame.height * 0.6))
    }

    private func drawCentered(_ text: String, in rect: CGRect, font: UIFont, color: UIColor) {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: style
        ]
        let size = (text as NSString).size(withAttributes: attributes)
        let drawRect = CGRect(
            x: rect.minX,
            y: rect.midY - size.height / 2,
            width: rect.width,
            height: size.height
        )
        (text as NSString).draw(in: drawRect, withAttributes: attributes)
    }

    /// The balloon: a rounded bubble joined to the pressed key by a curved neck.
    private func balloonPath(key: CGRect, bubble: CGRect) -> UIBezierPath {
        let keyRadius: CGFloat = 5.5
        let bubbleRadius: CGFloat = 9
        let neckTop = bubble.maxY
        let mid = (key.minY + neckTop) / 2
        let path = UIBezierPath()

        path.move(to: CGPoint(x: key.minX + keyRadius, y: key.maxY))
        path.addArc(withCenter: CGPoint(x: key.minX + keyRadius, y: key.maxY - keyRadius),
                    radius: keyRadius, startAngle: .pi / 2, endAngle: .pi, clockwise: true)
        path.addLine(to: CGPoint(x: key.minX, y: key.minY))
        path.addCurve(to: CGPoint(x: bubble.minX, y: neckTop - 2),
                      controlPoint1: CGPoint(x: key.minX, y: mid),
                      controlPoint2: CGPoint(x: bubble.minX, y: mid))
        path.addLine(to: CGPoint(x: bubble.minX, y: bubble.minY + bubbleRadius))
        path.addArc(withCenter: CGPoint(x: bubble.minX + bubbleRadius, y: bubble.minY + bubbleRadius),
                    radius: bubbleRadius, startAngle: .pi, endAngle: .pi * 1.5, clockwise: true)
        path.addLine(to: CGPoint(x: bubble.maxX - bubbleRadius, y: bubble.minY))
        path.addArc(withCenter: CGPoint(x: bubble.maxX - bubbleRadius, y: bubble.minY + bubbleRadius),
                    radius: bubbleRadius, startAngle: .pi * 1.5, endAngle: 0, clockwise: true)
        path.addLine(to: CGPoint(x: bubble.maxX, y: neckTop - 2))
        path.addCurve(to: CGPoint(x: key.maxX, y: key.minY),
                      controlPoint1: CGPoint(x: bubble.maxX, y: mid),
                      controlPoint2: CGPoint(x: key.maxX, y: mid))
        path.addLine(to: CGPoint(x: key.maxX, y: key.maxY - keyRadius))
        path.addArc(withCenter: CGPoint(x: key.maxX - keyRadius, y: key.maxY - keyRadius),
                    radius: keyRadius, startAngle: 0, endAngle: .pi / 2, clockwise: true)
        path.close()
        return path
    }
}
