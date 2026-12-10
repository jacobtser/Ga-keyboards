import UIKit

/// A thin woven band along the top edge of the keyboard in kente colours
/// (gold, green, red and black): the keyboard's signature detail.
final class KenteStripeView: UIView {

    static let height: CGFloat = 3

    /// Repeating weave, as (colour, width in points).
    private static let weave: [(UIColor, CGFloat)] = [
        (KenteColors.gold, 7), (KenteColors.green, 3), (KenteColors.red, 2),
        (KenteColors.gold, 3), (KenteColors.black, 4), (KenteColors.green, 5)
    ]

    private static let patternImage: UIImage = {
        let weave = KenteStripeView.weave
        let height = KenteStripeView.height
        let width = weave.reduce(CGFloat(0)) { $0 + $1.1 }
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: height))
        return renderer.image { context in
            var x: CGFloat = 0
            for (color, segment) in weave {
                color.setFill()
                context.fill(CGRect(x: x, y: 0, width: segment, height: height))
                x += segment
            }
        }
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        backgroundColor = UIColor(patternImage: Self.patternImage)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func apply(palette: KeyboardPalette) {
        // Slightly quieter on the dark theme so it does not glare.
        alpha = palette.isDark ? 0.8 : 1
    }
}

enum KenteColors {
    static let gold = UIColor(red: 242 / 255, green: 177 / 255, blue: 60 / 255, alpha: 1)
    static let green = UIColor(red: 15 / 255, green: 107 / 255, blue: 79 / 255, alpha: 1)
    static let red = UIColor(red: 178 / 255, green: 40 / 255, blue: 36 / 255, alpha: 1)
    static let black = UIColor(red: 27 / 255, green: 26 / 255, blue: 23 / 255, alpha: 1)
}
