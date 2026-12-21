# Gã Keyboard for iOS

A system keyboard for iPhone and iPad with the full Gã alphabet (ɛ, ŋ, ɔ on
the main keys) and all six forms of every vowel.

![Design preview](../docs/screenshots/ios-design-preview.png)

*The preview is drawn from the layout code with Noto Sans; on a device the keys
use Apple's system font.*

## What it does

- **The 26-letter Gã alphabet on its own keys:** QWERTY with ɛ, ŋ and ɔ in
  place of q, x and c, and v on its own key. Hold ɛ, ŋ or ɔ for q, x or c.
- **Digraphs:** hold g, k, n, ŋ, s, t, h or j for gb gw, kp kw, ny, ŋm ŋw,
  sh shw, ts tsw, hw and jw (title case with shift, all caps with caps lock).
  Keys with a small dot open a strip when held.
- **Tone bar:** after any vowel, the bar above the keys shows its six forms
  (plain, high, low, nasal, nasal high, nasal low). Tap one to change the vowel
  you just typed.
- **Hold a vowel** to open the same six forms in a balloon; slide and let go.
- **Native feel:** key balloons on iPhone, shift (tap), caps lock (double-tap),
  automatic capitals, double-space full stop, delete that speeds up and then
  deletes words, hold-and-slide on the space bar to move the cursor, a blue
  return key for Go/Search/Send/Done, `@`/`/`/`.` keys in email and web fields,
  the numbers page in number fields, and a hide-keyboard key on iPad.
- **Settings inside the keyboard** (slider button on the left of the tone
  bar): Auto, Light, Dark and Kente themes, key clicks, haptics, capitals and
  the double-space full stop. They work without Full Access.
- **VoiceOver:** every key is labelled; vowels offer their six forms as
  actions (swipe up or down).
- **Private:** no network code, no analytics, nothing typed is stored. Full
  Access only enables key clicks and haptics.

The keyboard identifies its language as Gã (`gaa`).

## Get an installable file without a Mac

Every push and pull request runs the **CI** workflow. Its `ios` job runs
`swift test` (character table, layout and text rules), builds the app and
keyboard on a GitHub macOS runner, and uploads **ga-keyboard-unsigned-ipa** on
the run's page under *Artifacts*.

After a green build on `main`, the `publish` job also puts the latest
`GaKeyboard.apk` and `GaKeyboard-unsigned.ipa` (with `SHA256SUMS.txt`) on the
`builds` branch, which the website's Gã download page copies from.

Public repositories get GitHub's macOS runners free. A private repository
needs the account's Actions billing in good standing.

### Install the IPA with Sideloadly (Windows or Mac)

1. Download and unzip the artifact to get `GaKeyboard-unsigned.ipa`.
2. Install [Sideloadly](https://sideloadly.io) and connect the iPhone or iPad
   with a cable. Turn on **Developer Mode** on the device if iOS asks
   (*Settings → Privacy & Security → Developer Mode*).
3. Drag the IPA into Sideloadly, enter your Apple ID and press **Start**.
4. On the device: *Settings → General → VPN & Device Management*, then trust
   your Apple ID.
5. Open **Gã Keyboard** and follow its three setup steps.

With a free Apple ID the install lasts 7 days; sideload again to renew (your
settings stay). A paid Apple Developer account makes it last a year.

## Build and run with Xcode (Mac)

Requirements: macOS with Xcode 15 or newer and
[XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
cd ios
xcodegen generate
open GaKeyboard.xcodeproj
```

1. In Xcode, select the **GaKeyboard** target, open *Signing & Capabilities*
   and pick your team (a free Apple ID works). Do the same for
   **GaKeyboardExtension**.
2. If Xcode says the bundle ID is taken, change `com.jacobtser.gakeyboard` in
   `project.yml` (the keyboard must stay `<app ID>.keyboard`), run
   `xcodegen generate` again, and reopen.
3. Connect the iPhone, choose it as the run destination, and press Run.
4. On the device: *Settings → General → Keyboard → Keyboards → Add New
   Keyboard → Gã*. Then tap or hold the globe key in any text field.

No App Group or other special capability is needed, so a free Apple ID can sign
both targets.

## TestFlight and the App Store

Both need a paid Apple Developer Program membership. Then:

1. Set your team ID in `project.yml` (`DEVELOPMENT_TEAM`) and register the two
   bundle IDs in App Store Connect.
2. In Xcode choose *Product → Archive*, then *Distribute App → App Store
   Connect*.
3. Add testers in TestFlight, or fill in the listing (screenshots, description,
   privacy answers: no data collected) and submit for review.

Apple's review rules for keyboards are already met: the keyboard works without
Full Access, shows the globe key whenever iOS asks for it, has no network
access, and the app explains how to turn it on.

## Code map

| Path | Purpose |
| --- | --- |
| `GaKeyboardExtension/KeyboardViewController.swift` | Talks to the text field: inserting, deleting, cursor moves, return key and capitals. |
| `GaKeyboardExtension/KeyboardView.swift` | Layout, multi-finger touch tracking, shift, pages, delete repeat, settings panel. |
| `GaKeyboardExtension/KeyCapView.swift` | One key: colours, labels, VoiceOver. |
| `GaKeyboardExtension/KeyPopupView.swift` | Key balloons and the hold-a-vowel tone strip. |
| `GaKeyboardExtension/ToneBarView.swift` | The bar that shows a vowel's six forms. |
| `GaKeyboardExtension/SettingsPanelView.swift`, `KeyboardSettings.swift` | In-keyboard settings. |
| `GaKeyboardExtension/KeyboardLayout.swift`, `KeyboardTheme.swift` | Keys per page and theme colours. |
| `Shared/GaCharacters.swift` | The Gã letters and the six forms of each vowel (NFC). |
| `Shared/GaText.swift` | Text rules with no UIKit: tone detection, capitals, word delete, double space. |
| `Package.swift`, `Tests/` | `swift test` for the character table, layout and text rules (any Mac; CI runs it). |
| `GaKeyboard/` | The setup app: steps, try-it field, tone chart, tips. |
| `project.yml` | XcodeGen project (bundle IDs, version, deployment target iOS 15). |

The app icon is drawn by `tools/make_ios_icon.py`.

## Platform limits

- iOS doesn't let keyboard extensions use the microphone, so there is no voice
  key. Dictate with the system keyboard and switch back.
- Secure fields (passwords) always use the system keyboard.
- Key clicks follow the iPhone's own *Keyboard Clicks* setting and, like
  haptics, need Full Access.
