# Privacy policy — Ga Keyboard

**Last updated: 9 December 2026**

Ga Keyboard is an offline keyboard for typing the Ga language on Android and
iOS. This policy explains what the app and its keyboard extension do with your
data.

## Summary

- Ga Keyboard does **not** collect, log, sell, or share what you type.
- Ga Keyboard has **no network access**: the Android app does not request the
  `INTERNET` permission, and the iOS targets do not include networking code.
- There are no analytics, advertising, crash-reporting, or tracking SDKs.
- Settings are stored locally on your device.
- Voice input on Android is optional and uses the speech recognizer already
  installed on your device.

## What is stored on your device

The app stores only your keyboard preferences:

- theme (system, dark or light)
- key click sound on/off
- vibration on/off

On iOS these preferences are shared with the keyboard extension through an App
Group when **Allow Full Access** is enabled. Without Full Access the keyboard
uses system appearance and built-in defaults. On Android the preferences are
stored in the app's private storage.

No dictionary, typing history, clipboard content, or learned words are stored.

## Keyboard input

The keyboard sends the characters you tap directly to the app that currently
has focus, using the operating system's input-method APIs. Ga Keyboard does not
keep a copy of that text and does not transmit it anywhere.

The keyboard does not read the clipboard. It does not request access to your
contacts, photos, location, calendars, or files.

## Voice input

### Android

The microphone key opens a separate voice-input screen. The first time you use
it, Android asks for the `RECORD_AUDIO` permission. Granting it is optional;
the keyboard works normally without it.

When you record, audio is passed to the speech recognition service installed on
your device (typically Google's speech service). That service may process audio
on the device or on its own servers, subject to its own privacy policy. Ga
Keyboard does not store the audio and does not receive or store anything beyond
the text result that the speech service returns, which is inserted into the
field you were editing. You can revoke microphone access at any time in Android
Settings.

### iOS

Third-party iOS keyboard extensions cannot open the microphone or start
dictation. The microphone key only displays an explanation. No audio is
recorded by Ga Keyboard on iOS. If you dictate with the system keyboard, that
audio is handled by Apple under Apple's privacy policy.

## Permissions

| Platform | Permission | Why |
| --- | --- | --- |
| Android | `RECORD_AUDIO` | Optional voice input through the system speech recognizer. |
| iOS | Microphone | Not requested; unavailable to keyboard extensions. |
| iOS | Allow Full Access | Optional. Used only to share theme/sound preferences between the app and keyboard. Typing works without it. |

Ga Keyboard does not request internet, location, contacts, storage, camera, or
clipboard permissions.

## Children

The keyboard does not collect personal information from anyone, including
children. Voice input is initiated only by the user and is handled by the
platform speech service described above.

## Third-party components

The bundled Noto Sans font is licensed under the SIL Open Font License 1.1. It
is a font file, not a service, and performs no data collection. No other
third-party libraries collect data.

## Changes

If this policy changes, the updated version will be included with the app
source and will show a new "last updated" date.

## Contact

For privacy questions, contact the project maintainer through the repository
where this project is distributed.
