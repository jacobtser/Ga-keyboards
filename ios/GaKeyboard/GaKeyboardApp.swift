import SwiftUI
import UIKit

@main
struct GaKeyboardApp: App {

    init() {
        SharedSettings.registerDefaults()
        GaFont.registerBundledFont()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
