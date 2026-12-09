# Testing Ga Keyboard

This guide covers the automated checks and the manual test pass used for the
Android IME and the iOS keyboard extension.

## Automated checks

### Android unit tests

```bash
cd android
./gradlew testDebugUnitTest
```

Coverage:

- `GaCharactersTest` — every vowel has six forms; combining-mark order; Ga
  uppercase mapping (`Ɛ`, `Ŋ`, `Ɔ`); the six-form count for all seven vowels.
- `TextEditingTest` — trailing grapheme-cluster length used by Delete, including
  combining accents, emoji and surrogate pairs.

Test reports are written to
`android/app/build/reports/tests/testDebugUnitTest/index.html`.

### Android build

```bash
cd android
./gradlew assembleDebug
```

### Font coverage

```bash
python tools/verify_font.py NotoSans-Ga.ttf
```

The script checks that the bundled font contains every ASCII, Latin, IPA,
combining-diacritic, punctuation and currency code point the layout can
produce.

## Android emulator pass

These commands use a headless emulator so they work over a terminal. Replace
`ga-test` with your AVD name if needed.

```bash
emulator -avd ga-test -no-snapshot -no-audio -no-boot-anim \
  -no-window -gpu swiftshader_indirect
adb wait-for-device
adb shell getprop sys.boot_completed     # wait for "1"
```

Install and enable the keyboard:

```bash
adb install -r android/app/build/outputs/apk/debug/app-debug.apk
adb shell ime enable com.gakeyboard.ime/.GaKeyboardService
adb shell ime set com.gakeyboard.ime/.GaKeyboardService
adb shell ime list -s
```

Open the setup app:

```bash
adb shell am start -n com.gakeyboard.ime/.SetupActivity
```

### Manual checklist

1. **Setup screen** shows both steps as complete once the IME is enabled and
   selected.
2. **Try it field** opens the keyboard and accepts text.
3. **Letters** — type `ŋ`, `ɔ`, `ɛ`; check the glyphs render in the bundled font
   rather than as boxes.
4. **Accent strip** — press and hold each vowel. The strip shows six forms
   (plain, acute, grave, nasal, nasal + acute, nasal + grave). Slide and release
   to insert the highlighted form.
5. **Shift** — tap once for one uppercase letter; the next letter returns to
   lowercase. Long-press Shift for caps lock, then tap Shift to release it.
   Uppercase Ga letters are `Ɛ`, `Ŋ`, `Ɔ`.
6. **Delete** — delete a vowel with a combining accent in one tap; the whole
   grapheme cluster should disappear.
7. **Double-space** — tapping Space twice quickly produces `. ` with one space.
8. **Symbols** — both symbol pages open and return to letters; `₵` inserts.
9. **Return** — the Return label follows the field (`Search` in a search box,
   `Send` in a message field, etc.) and triggers the editor action.
10. **Theme** — System / Dark / Light changes apply to the keyboard immediately.
11. **Sound and vibration** — toggles take effect on the next key press.
12. **Globe** — switches to the next IME; long-press opens the picker.
13. **Voice input (Android)** — tap the mic. Grant microphone permission when
    prompted, dictate a short phrase, and confirm the text lands in the focused
    field after the dialog closes. Try with the target app behind the dialog to
    exercise the queued-result path.
14. **Rotation** — rotate the device with the keyboard open; the layout should
    re-measure without clipping.
15. **Dark mode** — switch the system theme while the keyboard is open and
    confirm the palette follows when set to System.

### Screenshots

Capture to the device first, then pull the PNG (this avoids PowerShell
redirection corrupting the binary):

```bash
adb shell screencap -p /sdcard/ga-keyboard.png
adb pull /sdcard/ga-keyboard.png docs/screenshots/android-letters.png
```

Useful shots: setup screen, letter page light, letter page dark, accent strip,
symbol page, and the voice dialog.

## iOS device pass

The keyboard cannot be compiled on Windows; use a Mac with Xcode 15+.

```bash
brew install xcodegen
cd ios
xcodegen generate
open GaKeyboard.xcodeproj
```

Set a development team for both targets and enable the
`group.com.gakeyboard.app` App Group. Run the **GaKeyboard** app on a device,
then add the keyboard in *Settings → General → Keyboard → Keyboards → Add New
Keyboard → Ga Keyboard*.

### Manual checklist

1. The setup app lists the two installation steps and opens Settings.
2. The **Try it** field accepts Ga text and long-press accents.
3. The keyboard appears in other apps and can be switched with the globe key.
4. Shift, caps lock, delete, double-space period and Return labels behave as on
   Android.
5. Theme and sound/haptics settings sync from the app when **Allow Full Access**
   is on; the keyboard still works when it is off.
6. The mic key shows the iOS limitation notice instead of failing silently.
7. Rotate the device and check the keyboard height and key hit areas.
8. Test in Messages, Safari (search field), Notes and a secure text field
   (keyboard should still appear; no text is stored by the keyboard).

### Known platform limitations

- iOS keyboard extensions cannot access the microphone or start dictation; use
  the system keyboard's dictation and switch back.
- Shared settings require Full Access; without it the extension uses its own
  defaults.
- The Xcode project is generated from `ios/project.yml`; regenerate it after
  adding source files.
