import UIKit
import SwiftUI
import CoreText

enum GaFont {

    static let postScriptName = "NotoSans-Regular"
    static let resourceName = "NotoSans-Regular"
    static let resourceExtension = "ttf"

    /// Registers the bundled font for the current process. Safe to call more
    /// than once; duplicate registration errors are ignored.
    static func registerBundledFont() {
        guard let url = Bundle.main.url(
            forResource: resourceName,
            withExtension: resourceExtension
        ) else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }

    static func uiFont(ofSize size: CGFloat) -> UIFont {
        UIFont(name: postScriptName, size: size)
            ?? UIFont.systemFont(ofSize: size)
    }

    static func swiftUIFont(size: CGFloat) -> Font {
        Font.custom(postScriptName, size: size)
    }
}
