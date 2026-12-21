import SwiftUI

@main
struct GaKeyboardApp: App {

    init() {
        GaFont.registerBundledFont()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
