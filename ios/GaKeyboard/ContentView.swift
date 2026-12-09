import SwiftUI
import UIKit

struct ContentView: View {

    @AppStorage(SharedSettings.Key.themeMode, store: SharedSettings.defaults)
    private var themeModeRaw = KeyboardThemeMode.system.rawValue

    @AppStorage(SharedSettings.Key.soundEnabled, store: SharedSettings.defaults)
    private var soundEnabled = true

    @AppStorage(SharedSettings.Key.hapticsEnabled, store: SharedSettings.defaults)
    private var hapticsEnabled = true

    @State private var sampleText = ""
    @Environment(\.openURL) private var openURL

    private let brandGreen = Color.kenteGreen
    private let deepGreen = Color(red: 10 / 255, green: 77 / 255, blue: 57 / 255)

    private var themeMode: KeyboardThemeMode {
        KeyboardThemeMode(rawValue: themeModeRaw) ?? .system
    }

    private var preferredScheme: ColorScheme? {
        switch themeMode {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                setupCard
                tryCard
                appearanceCard
                voiceCard
                charactersCard
                privacyCard
                footer
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 36)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .tint(brandGreen)
        .preferredColorScheme(preferredScheme)
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [brandGreen, deepGreen],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Text("Ga")
                    .font(GaFont.swiftUIFont(size: 30))
                    .foregroundColor(.white)
            }
            .frame(width: 72, height: 72)
            .shadow(color: brandGreen.opacity(0.25), radius: 10, x: 0, y: 6)

            VStack(alignment: .leading, spacing: 4) {
                Text("Ga Keyboard")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text("ɛ · ɔ · ŋ and every vowel intonation")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.bottom, 4)
    }

    // MARK: - Setup

    private var setupCard: some View {
        Card {
            SectionHeader(
                icon: "keyboard",
                title: "Set up your keyboard",
                tint: brandGreen
            )

            StepRow(number: 1, text: "Open Settings → General → Keyboard → Keyboards → Add New Keyboard.")
            StepRow(number: 2, text: "Choose Ga Keyboard from the list.")
            StepRow(number: 3, text: "Tap Ga Keyboard, then turn on Allow Full Access if you want theme and sound settings to sync. Typing works without it.")
            StepRow(number: 4, text: "In any app, touch a text field and use the globe key to switch to Ga Keyboard.")

            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            } label: {
                Label("Open Settings", systemImage: "gear")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
    }

    // MARK: - Try it

    private var tryCard: some View {
        Card {
            SectionHeader(icon: "hand.tap", title: "Try it", tint: brandGreen)

            ZStack(alignment: .topLeading) {
                if sampleText.isEmpty {
                    Text("Tap here, then use the Ga keyboard. Press and hold a vowel for its intonation strip.")
                        .font(.system(size: 15))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .allowsHitTesting(false)
                }

                GaTextEditor(text: $sampleText)
                    .frame(height: 120)
            }
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.primary.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )

            Text("Tip: tap a vowel for its plain form. Press and hold to choose acute, grave, nasal or nasal + tone.")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Appearance & feedback

    private var appearanceCard: some View {
        Card {
            SectionHeader(icon: "paintbrush", title: "Appearance & feedback", tint: brandGreen)

            Text("Keyboard theme")
                .font(.subheadline.weight(.medium))

            Picker("Keyboard theme", selection: Binding(
                get: { themeMode },
                set: { themeModeRaw = $0.rawValue }
            )) {
                ForEach(KeyboardThemeMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            Divider()

            Toggle(isOn: $soundEnabled) {
                Label("Key click sound", systemImage: "speaker.wave.2")
            }

            Toggle(isOn: $hapticsEnabled) {
                Label("Vibration", systemImage: "iphone.radiowaves.left.and.right")
            }

            Text("Theme and feedback settings sync to the keyboard when Allow Full Access is on. Otherwise the keyboard follows the system appearance and uses its defaults.")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Voice

    private var voiceCard: some View {
        Card {
            SectionHeader(icon: "mic", title: "Voice input", tint: brandGreen)

            Text("iOS does not let third-party keyboards open the microphone or start dictation. The microphone key on the Ga keyboard shows a reminder instead.")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Text("To dictate, switch to the system keyboard, tap its microphone key, then switch back to Ga Keyboard. The text you dictate stays in the app you are using.")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Characters

    private var charactersCard: some View {
        Card {
            SectionHeader(icon: "character.book.closed", title: "All supported vowel forms", tint: brandGreen)

            ForEach(GaCharacters.vowelBases, id: \.self) { base in
                let forms = GaCharacters.lowercaseVariants(for: base)
                HStack(spacing: 6) {
                    Text(base)
                        .font(GaFont.swiftUIFont(size: 19))
                        .foregroundColor(.secondary)
                        .frame(width: 22, alignment: .leading)

                    ForEach(forms, id: \.self) { form in
                        Text(form)
                            .font(GaFont.swiftUIFont(size: 18))
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.primary.opacity(0.05))
                            )
                    }
                }
            }

            Text("Consonants: b c d f g h j k l m n p r s t w y z, plus ŋ.")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Privacy

    private var privacyCard: some View {
        Card {
            SectionHeader(icon: "lock.shield", title: "Privacy first", tint: brandGreen)

            Text("This keyboard has no network access and never collects what you type. Settings are stored on your device. Nothing is sent to a server, and no analytics or advertising SDKs are included.")
                .font(.footnote)
                .foregroundColor(.secondary)

            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundColor(brandGreen)
                Text("No internet permission · No keystroke logging")
                    .font(.caption.weight(.medium))
                    .foregroundColor(.secondary)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 4) {
            Text("Ga Keyboard 1.0.0")
                .font(.caption)
                .foregroundColor(.secondary)
            Text("Made for Ga speakers in Ghana and everywhere.")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }
}

// MARK: - Building blocks

private struct Card<Content: View>: View {

    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.primary.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct SectionHeader: View {

    let icon: String
    let title: String
    let tint: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(tint)
                .frame(width: 30, height: 30)
                .background(tint.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

            Text(title)
                .font(.headline)
        }
    }
}

private struct StepRow: View {

    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .foregroundColor(.white)
                .frame(width: 22, height: 22)
                .background(Color.kenteGreen)
                .clipShape(Circle())

            Text(text)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct GaTextEditor: UIViewRepresentable {

    @Binding var text: String

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.backgroundColor = .clear
        textView.font = GaFont.uiFont(ofSize: 19)
        textView.delegate = context.coordinator
        textView.textContainerInset = UIEdgeInsets(top: 10, left: 8, bottom: 10, right: 8)
        textView.autocorrectionType = .no
        textView.spellCheckingType = .no
        textView.smartQuotesType = .no
        textView.smartDashesType = .no
        textView.smartInsertDeleteType = .no
        textView.text = text
        return textView
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        if uiView.text != text {
            uiView.text = text
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {

        private let text: Binding<String>

        init(text: Binding<String>) {
            self.text = text
        }

        func textViewDidChange(_ textView: UITextView) {
            text.wrappedValue = textView.text
        }
    }
}

private extension Color {
    /// "Kente" brand green, shared with the keyboard's light-theme accent.
    static let kenteGreen = Color(red: 15 / 255, green: 107 / 255, blue: 79 / 255)
}
