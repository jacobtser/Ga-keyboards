# Ga Keyboard

A native Ga-language keyboard for **Android** and **iOS**. It puts the full Ga
alphabet on a familiar QWERTY footprint and makes every vowel intonation
reachable with a press-and-hold accent strip.

The keyboard is built as a real system keyboard on both platforms:

- **Android** — Kotlin `InputMethodService` (the `android/` project).
- **iOS** — Swift `UIInputViewController` keyboard extension (the `ios/` project).

## Features

- **Ga letters on the main layout** — `ɛ`, `ŋ` and `ɔ` are first-class keys, not
  buried in a symbol page.
- **Every vowel form** — plain, acute, grave, nasal, nasal + acute and
  nasal + grave for `i e ɛ a ɔ o u` (see the table below).
- **Press-and-hold accents** — hold any vowel to open a strip with all six
  forms; slide to the one you want and release. Uppercase works too (`Ɛ`, `Ŋ`,
  `Ɔ`).
- **q, x and v are still there** — `ɛ`, `ŋ` and `ɔ` take their QWERTY keys, so
  hold `ɛ` for `q`, `ŋ` for `x` and `ɔ` for `v` (last option in the strip).
  Email addresses, URLs and loanwords stay typeable.
- **Shift and caps lock** — tap Shift for one capital, long-press it for caps
  lock. Auto-shift follows the field's capitalisation setting (none in email,
  URL or password fields).
- **Numbers and symbols** — two symbol pages with the cedi sign (`₵`), common
  punctuation, brackets, currency and typographic quotes.
- **Double-space period** — tap Space twice quickly to insert `. `.
- **Smart Return key** — the label and action follow the text field (`Go`,
  `Search`, `Send`, `Next`, `Done`).
- **Voice input on Android** — the mic key opens a small dictation dialog that
  uses the device speech recogniser and inserts the result into the current
  text field. Results that arrive while the dialog still has focus are queued
  and committed when the keyboard returns.
- **Themes and feedback** — System / Dark / Light themes, key-click sound and
  vibration, configurable from the app.
- **Privacy first** — no internet permission on Android, no networking code on
  iOS, no keystroke logging, no analytics. See [Privacy](#privacy).

## Layout

The letter page follows the supplied mock-up:

| Row | Keys |
| --- | --- |
| 1 | `ɛ` `w` `e` `r` `t` `y` `u` `i` `o` `p` |
| 2 | `a` `s` `d` `f` `g` `h` `j` `k` `l` |
| 3 | `Shift` `z` `ŋ` `c` `ɔ` `b` `n` `m` `Delete` |
| 4 | `123` `Globe` `Mic` `Space` `Return` |

The symbol pages add digits, punctuation, `₵`, brackets, currency and
typographic quotes. The globe key switches to the next keyboard; long-press it
to open the input-method picker.

## Ga character inventory

Each vowel has six written forms. Where Unicode provides a precomposed letter
the keyboard uses it; otherwise the combining tilde/tone marks are appended
(tilde first, then tone).

| Base | Plain | Acute | Grave | Nasal | Nasal + acute | Nasal + grave |
| --- | --- | --- | --- | --- | --- | --- |
| i | i | í | ì | ĩ | ĩ́ | ĩ̀ |
| e | e | é | è | ẽ | ẽ́ | ẽ̀ |
| ɛ | ɛ | ɛ́ | ɛ̀ | ɛ̃ | ɛ̃́ | ɛ̃̀ |
| a | a | á | à | ã | ã́ | ã̀ |
| ɔ | ɔ | ɔ́ | ɔ̀ | ɔ̃ | ɔ̃́ | ɔ̃̀ |
| o | o | ó | ò | õ | ṍ | õ̀ |
| u | u | ú | ù | ũ | ṹ | ũ̀ |

Uppercase forms use `Ɛ`, `Ŋ` and `Ɔ` and keep the same combining marks.

## Project structure

```
android/          Native Android keyboard (Kotlin, minSdk 23, compileSdk 34)
  app/src/main/java/com/gakeyboard/ime/
    GaKeyboardService.kt      InputMethodService and text committal
    VoiceInputActivity.kt     Android speech-recognition dialog
    keyboard/GaCharacters.kt  Complete Ga character table
    keyboard/KeyboardLayout.kt Key model for letters and symbols
    keyboard/KeyboardView.kt  Custom-drawn keyboard, accents, themes
    keyboard/TextEditing.kt   Grapheme-aware deletion
  app/src/test/               Unit tests for characters and text editing

ios/              XcodeGen project spec + Swift sources
  project.yml               Generates GaKeyboard.xcodeproj
  GaKeyboard/               Container app (setup, try-it field, settings)
  GaKeyboardExtension/      UIInputViewController keyboard extension
  Shared/                   Character table, font helper, shared settings

tools/            Font subsetting/verification and icon generation scripts
docs/             Testing guide and screenshots
NotoSans-Ga.ttf   Subsetted Noto Sans containing every keyboard glyph
OFL.txt           SIL Open Font License for Noto Sans
```

## Build and run — Android

Requirements: JDK 17, Android SDK with platform 34 and build-tools, an
`ANDROID_HOME` variable or `android/local.properties` containing `sdk.dir`.

```bash
cd android
./gradlew assembleDebug          # Windows: gradlew.bat assembleDebug
./gradlew testDebugUnitTest      # character-table and editing tests
```

The debug APK is written to:

```
android/app/build/outputs/apk/debug/app-debug.apk
```

Install and enable it on a device or emulator:

```bash
adb install -r android/app/build/outputs/apk/debug/app-debug.apk
```

Then open **Ga Keyboard** from the launcher and follow the two setup steps:

1. **Enable Ga Keyboard** in *Settings → System → Languages & input → On-screen
   keyboard → Manage keyboards*.
2. **Choose Ga Keyboard** as the current input method (the app opens the
   picker).

After that, use the globe key in any text field to switch to it. The app's
**Try it** field is a quick place to test the layout and accent strips.

For a release build, configure your own signing key in
`android/app/build.gradle.kts`; no signing material is included in this
repository.

## Build and run — iOS

Building the iOS keyboard requires macOS with Xcode 15 or newer. The project is
defined with [XcodeGen](https://github.com/yonaskolb/XcodeGen), so the generated
`.xcodeproj` is not committed.

```bash
brew install xcodegen
cd ios
xcodegen generate
open GaKeyboard.xcodeproj
```

In Xcode:

1. Select the **GaKeyboard** target and set your development team and a unique
   bundle identifier (the default is `com.gakeyboard.app`).
2. Set the same team for **GaKeyboardExtension**
   (`com.gakeyboard.app.keyboard`).
3. Enable the **App Groups** capability on both targets with
   `group.com.gakeyboard.app` so the app and keyboard can share settings.
4. Run the app on a device (keyboard extensions are best tested on hardware;
   the Simulator can also add the keyboard).

On the device, enable the keyboard in *Settings → General → Keyboard →
Keyboards → Add New Keyboard → Ga Keyboard*. Turn on **Allow Full Access** if
you want theme and feedback settings to sync from the app; the keyboard itself
works without it.

### iOS voice input

Apple does not allow third-party keyboard extensions to open the microphone or
start dictation. The mic key therefore shows a short notice. To dictate,
switch to the system keyboard, use its microphone key, then switch back to Ga
Keyboard. This is an iOS platform limitation, not a missing feature in the
keyboard.

## Font and icons

The bundled `NotoSans-Ga.ttf` is a subset of Noto Sans that covers ASCII, Latin
Extended, IPA extensions, combining diacritics, punctuation and currency signs
used by the keyboard. The original font and its licence are in `OFL.txt`.

To verify a font covers every glyph used by the layout:

```bash
python tools/verify_font.py NotoSans-Ga.ttf
```

`tools/make_icons.py` regenerates the Android adaptive-icon foregrounds and the
iOS app icon from the same source design.

## Testing

See [docs/TESTING.md](docs/TESTING.md) for the Android emulator checklist,
manual iOS steps and the unit-test coverage. Screenshots live in
`docs/screenshots/`.

Quick checks:

```bash
cd android
./gradlew testDebugUnitTest
```

## Privacy

Ga Keyboard is designed to work entirely on the device:

- The Android manifest requests **no internet permission** and there is no
  networking code.
- The iOS targets contain no networking code and no analytics SDKs.
- Typed text is never logged, stored or sent anywhere.
- Android dictation is performed by the device's speech-recognition service;
  the Ga Keyboard app only receives the recognised text and inserts it.
- Theme, sound and vibration preferences are stored locally
  (`SharedPreferences` on Android, `UserDefaults`/App Group on iOS).

## Licence

The keyboard source is provided as-is for the Ga language community. The
bundled Noto Sans font is licensed under the SIL Open Font License; see
[OFL.txt](OFL.txt) for the full text.
