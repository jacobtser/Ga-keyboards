# Ga Keyboard for iOS

This folder contains the complete iOS app and keyboard extension sources. The
keyboard uses the same Ga layout and six-form vowel strips as the Android
version.

## Requirements

- macOS with Xcode 15 or newer
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)
- An Apple development team for running on a device (the simulator does not
  need one)

## Generate and run

```sh
cd ios
xcodegen generate
open GaKeyboard.xcodeproj
```

1. Select the **GaKeyboard** project in Xcode.
2. For both the **GaKeyboard** app and **GaKeyboardExtension** targets, choose
   your team under *Signing & Capabilities*. Change the bundle identifiers if
   they clash with an existing registration.
3. The App Group `group.com.gakeyboard.app` is declared in both entitlements.
   Register that group for your team, or change it in both entitlements and in
   `Shared/SharedSettings.swift`.
4. Run the app on a simulator or device.
5. On the device, open **Settings → General → Keyboard → Keyboards → Add New
   Keyboard → Ga Keyboard**. Turn on **Allow Full Access** only if you want the
   app's theme and feedback settings to reach the keyboard. Typing works
   without it.
6. Open any text field, touch and hold the globe key if needed, and choose Ga
   Keyboard.

## What is included

| Path | Purpose |
| --- | --- |
| `GaKeyboard/` | SwiftUI setup app: instructions, live test field, theme and feedback settings, character reference, privacy note. |
| `GaKeyboardExtension/` | Custom keyboard: layout, key rendering, accent strips, shift/caps, delete repeat, return labels. |
| `Shared/` | Ga character tables and settings shared by the app and extension. |
| `project.yml` | XcodeGen project definition. |
| `GaKeyboard/Resources/`, `GaKeyboardExtension/Resources/` | Bundled Noto Sans subset and its OFL license. |

The app group is used only for three preferences: theme mode, key-click sound,
and haptics. No typed text is written to shared storage.

## Font

The bundled `NotoSans-Regular.ttf` is a subset of Noto Sans that covers every
Ga letter and combining mark used by the keyboard. It is registered with
CoreText at launch in both processes, so the keyboard does not depend on a
system font containing ɛ, ɔ, ŋ, or the combining tilde and tone marks.

## Known platform limits

- **Voice input:** iOS does not allow third-party keyboard extensions to open
  the microphone or start dictation. The microphone key shows an explanatory
  notice and suggests dictating with the system keyboard. This is an iOS
  restriction, not a missing feature in the extension.
- **Full Access:** without it, the extension cannot read the app group. It uses
  the system appearance and default sound/vibration settings; typing continues
  to work normally.
- **Return key:** custom keyboards can insert a newline but cannot invoke an
  arbitrary app action. The key label follows `returnKeyType`; the host app
  decides whether the newline submits, inserts a line, or does nothing.
- **Build status:** CI (`.github/workflows/ci.yml`) runs `swift test` for the
  character table and layout, and builds the app and keyboard extension for
  the iOS Simulator on every push. It has not yet been run on a physical
  device.
- **Key preview on the top row:** a keyboard extension cannot draw above its
  own frame, so the top-row preview grows over the key instead of floating
  above it.

## Customizing

- Layout and key weights: `GaKeyboardExtension/KeyboardLayout.swift`
- Colors and palettes: `GaKeyboardExtension/KeyboardTheme.swift`
- Key look and markers: `GaKeyboardExtension/KeyButton.swift`
- Long-press strip, key preview and kente band: `AccentPopupView.swift`,
  `KeyPreviewView.swift`, `KenteStripeView.swift`
- Digraphs, Latin fallbacks and the alphabet: `Shared/GaCharacters.swift`
- Vowel forms and uppercase mapping: `Shared/GaCharacters.swift`
- Bundle IDs, deployment target and signing settings: `project.yml`
