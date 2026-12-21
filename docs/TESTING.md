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

Get the app onto a device either from the **CI** GitHub Actions
artifact (unsigned IPA, install with Sideloadly or AltStore) or by building on a
Mac with Xcode 15+ (see `ios/README.md`). Then add the keyboard in
*Settings → General → Keyboard → Keyboards → Add New Keyboard → Gã*.

### Manual checklist

1. The setup app's **Open Settings** button opens the app's Settings page,
   which lists **Keyboards**.
2. The keyboard appears in other apps; the globe key (when shown) switches
   keyboards on tap and lists them on hold.
3. Type `ɛ`, then tap each form in the tone bar: the vowel is replaced each
   time, and the current form is highlighted. Repeat with a capital `Ɔ`.
4. Hold each vowel: the balloon shows six forms; sliding picks one and the
   release types it. Check the left- and right-most vowels (`ɛ`, `a`, `o`, `p`
   row edges) stay inside the screen.
5. Hold g, k, n, ŋ, s, t, h and j for their digraphs, and ɛ, ŋ, ɔ for q, x,
   c; check Gb with shift and GB with caps lock.
6. Type quickly with two thumbs: no letters are dropped or swapped.
7. Shift (tap), caps lock (double-tap), automatic capitals after `. `,
   double-space full stop, delete repeat and word delete.
8. Hold the space bar and slide: the cursor moves through text with tone marks
   without splitting a letter from its marks.
9. Return key labels and colour in Messages (send), Safari (go/search) and
   Notes (return); the return key is dimmed in empty fields that ask for it.
10. Email and URL fields show `@`, `/` and `.`; number fields open on `123`.
11. Settings panel: each theme (Auto in light and dark mode, Light, Dark,
    Kente), clicks and haptics with and without Full Access.
12. Rotate to landscape and try an iPad: heights, key sizes and the
    hide-keyboard key.
13. VoiceOver: keys are read out; a vowel's actions offer the six forms.

### Known platform limitations

- iOS keyboard extensions cannot use the microphone; dictate with the system
  keyboard and switch back.
- Secure text fields always use the system keyboard.
- The Xcode project is generated from `ios/project.yml`; regenerate it after
  adding source files.
