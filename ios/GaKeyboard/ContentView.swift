import SwiftUI
import UIKit

private enum Brand {
    static let ink = Color(red: 11 / 255, green: 31 / 255, blue: 42 / 255)
    static let teal = Color(red: 14 / 255, green: 90 / 255, blue: 102 / 255)
    static let gold = Color(red: 238 / 255, green: 174 / 255, blue: 41 / 255)
    static let cream = Color(red: 250 / 255, green: 241 / 255, blue: 225 / 255)
    static let green = Color(red: 22 / 255, green: 122 / 255, blue: 74 / 255)
    static let red = Color(red: 196 / 255, green: 42 / 255, blue: 36 / 255)
}

struct ContentView: View {

    @State private var practice = ""
    @State private var copiedForm: String?
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                hero
                setupCard
                practiceCard
                alphabetCard
                chartCard
                tipsCard
                privacyCard
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .overlay(alignment: .bottom) { copiedToast }
    }

    // MARK: Hero

    private var hero: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Brand.cream)
                    .frame(width: 92, height: 92)
                    .shadow(color: .black.opacity(0.35), radius: 10, x: 0, y: 6)
                Text("Gã")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundColor(Brand.ink)
                KenteStripe()
                    .frame(width: 92, height: 6)
                    .clipShape(RoundedRectangle(cornerRadius: 3))
                    .offset(y: 34)
            }
            .padding(.top, 28)
            .accessibilityHidden(true)

            Text("Gã Keyboard")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text("Every Gã letter and every tone, on iPhone and iPad.")
                .font(.callout)
                .foregroundColor(.white.opacity(0.85))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            HStack(spacing: 8) {
                ForEach(["ɛ", "ɔ", "ŋ", "ã́", "ɛ̃̀"], id: \.self) { letter in
                    Text(letter)
                        .font(GaFont.swiftUIFont(size: 20))
                        .foregroundColor(Brand.ink)
                        .frame(width: 40, height: 40)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Brand.cream))
                }
            }
            .padding(.bottom, 26)
            .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(colors: [Brand.teal, Brand.ink], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.top, 8)
    }

    // MARK: Setup

    private var setupCard: some View {
        Card(title: "Turn it on", systemImage: "keyboard") {
            VStack(alignment: .leading, spacing: 14) {
                Step(number: 1, text: "Tap Open Settings below, then tap Keyboards.")
                Step(number: 2, text: "Turn on Gã. Allow Full Access is optional: it only adds key clicks and haptics.")
                Step(number: 3, text: "In any text field, tap or hold the globe key and pick Gã.")
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                } label: {
                    Label("Open Settings", systemImage: "gear")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .foregroundColor(Brand.ink)
                        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Brand.gold))
                }
                .padding(.top, 4)
            }
        }
    }

    // MARK: Practice

    private var practiceCard: some View {
        Card(title: "Try it", systemImage: "character.cursor.ibeam") {
            VStack(alignment: .leading, spacing: 8) {
                TextField("Mi yɛ́ Gã…", text: $practice)
                    .font(GaFont.swiftUIFont(size: 20))
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(.tertiarySystemFill)))
                    .disableAutocorrection(true)
                Text("Switch to Gã with the globe key and type here.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: Alphabet

    private var alphabetCard: some View {
        Card(title: "The Gã alphabet", systemImage: "character.book.closed") {
            VStack(alignment: .leading, spacing: 12) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                    ForEach(GaCharacters.alphabet, id: \.self) { letter in
                        Text(GaCharacters.uppercase(letter) + letter)
                            .font(GaFont.swiftUIFont(size: 17))
                            .frame(maxWidth: .infinity, minHeight: 38)
                            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color(.tertiarySystemFill)))
                    }
                }
                Text("Digraphs: hold the first letter.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 6)], spacing: 6) {
                    ForEach(GaCharacters.allDigraphs, id: \.self) { cluster in
                        Text(cluster)
                            .font(GaFont.swiftUIFont(size: 16))
                            .foregroundColor(Brand.ink)
                            .frame(maxWidth: .infinity, minHeight: 32)
                            .background(Capsule().fill(Brand.gold.opacity(0.85)))
                    }
                }
                Text("c, q and x are not Gã letters. Hold ɔ, ɛ or ŋ to type them for names, emails and web addresses.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Chart

    private var chartCard: some View {
        Card(title: "Vowels and tones", systemImage: "textformat") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Everyday Gã spelling doesn't write tone, so plain vowels are usually enough. The marks are here for teaching, dictionaries and careful writing. Tap any form to copy it.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            ForEach(GaCharacters.formShortNames, id: \.self) { name in
                                Text(name)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundColor(.secondary)
                                    .frame(width: 56)
                            }
                        }
                        ForEach(GaCharacters.vowelBases, id: \.self) { base in
                            HStack(spacing: 6) {
                                ForEach(Array(GaCharacters.lowercaseVariants(for: base).enumerated()), id: \.offset) { item in
                                    formCell(item.element, name: GaCharacters.formNames[item.offset])
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func formCell(_ form: String, name: String) -> some View {
        Button {
            UIPasteboard.general.string = form
            withAnimation(.easeOut(duration: 0.2)) { copiedForm = form }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                withAnimation(.easeIn(duration: 0.2)) {
                    if copiedForm == form { copiedForm = nil }
                }
            }
        } label: {
            Text(form)
                .font(GaFont.swiftUIFont(size: 24))
                .foregroundColor(.primary)
                .frame(width: 56, height: 50)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(.tertiarySystemFill)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(form), \(name)")
        .accessibilityHint("Copies it")
    }

    @ViewBuilder
    private var copiedToast: some View {
        if let form = copiedForm {
            Text("Copied \(form)")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(Brand.ink)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Capsule().fill(Brand.gold))
                .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                .padding(.bottom, 24)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    // MARK: Tips

    private var tipsCard: some View {
        Card(title: "Tips", systemImage: "sparkles") {
            VStack(alignment: .leading, spacing: 12) {
                Tip(symbol: "hand.point.up.left", text: "Hold a vowel, slide to a tone and let go. Keys with a small dot have more letters when held.")
                Tip(symbol: "rectangle.topthird.inset.filled", text: "After any vowel, the bar above the keys shows all six forms. Tap one to change the vowel you just typed.")
                Tip(symbol: "arrow.left.and.right", text: "Hold the space bar and slide to move the cursor.")
                Tip(symbol: "capslock", text: "Double-tap shift for capitals: Ɛ, Ɔ and Ŋ included.")
                Tip(symbol: "slider.horizontal.3", text: "The slider button on the keyboard opens themes (Auto, Light, Dark, Kente), sounds and haptics.")
            }
        }
    }

    // MARK: Privacy

    private var privacyCard: some View {
        Card(title: "Private by design", systemImage: "lock.shield") {
            Text("Gã Keyboard has no network code and no analytics. Nothing you type is stored or sent anywhere. Full Access is only used for key clicks and haptics.")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Building blocks

private struct Card<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .foregroundColor(.primary)
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
    }
}

private struct Step: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.subheadline.weight(.bold))
                .foregroundColor(Brand.cream)
                .frame(width: 28, height: 28)
                .background(Circle().fill(Brand.teal))
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct Tip: View {
    let symbol: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.body)
                .foregroundColor(Brand.teal)
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct KenteStripe: View {
    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<10, id: \.self) { index in
                [Brand.gold, Brand.green, Brand.gold, Brand.red, Color.black][index % 5]
            }
        }
    }
}
