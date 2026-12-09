# Ga Keyboard layout

Both the Android and iOS keyboards use the same four-row letter layout. It is
the mock-up layout requested for the project: the Ga letters **ɛ**, **ɔ** and
**ŋ** replace **q**, **v** and **x** on a familiar QWERTY footprint.

```
ɛ   w   e   r   t   y   u   i   o   p
  a   s   d   f   g   h   j   k   l
  ⇧   z   ŋ   c   ɔ   b   n   m   ⌫
123  🌐  🎤           space          return
```

Rows two and three are inset by half a key so the keyboard keeps the familiar
staggered shape. The bottom row uses a wider space bar and a full-width return
key.

## Typing

| Action | Result |
| --- | --- |
| Tap a letter | Types that letter, or its uppercase form while shift is on. |
| Tap **⇧** once | One-shot shift. The next letter is uppercase. |
| Double-tap **⇧** | Caps lock. |
| Long-press **⇧** | Caps lock. |
| Tap **⌫** | Deletes one grapheme. Combined letters such as `ɛ̃́` are deleted as one character. |
| Hold **⌫** | Repeats deletion. |
| Double-tap **space** | Inserts a period and a space. |
| Tap **123** / **ABC** | Switches between letters and symbols. |
| Tap **#+=** / **123** | Switches between the two symbol pages. |
| Tap **🌐** | Switches to the next keyboard, or opens the system keyboard picker. |
| Tap **🎤** | Android: opens voice input. iOS: shows the platform limitation notice. |
| Tap **return** | Performs the editor action when the field defines one; otherwise inserts a newline. |

The return key label follows the field: `return`, `go`, `search`, `send`,
`next`, `done`, `continue`, `join`, `route`, or `call`.

## Vowel intonations

Every vowel has six written forms: plain, acute (high tone), grave (low tone),
nasal, nasal + acute, and nasal + grave. Tapping a vowel types the plain form.
Pressing and holding opens an accent strip above the key; slide to the form you
want and release.

`ɛ`, `ŋ` and `ɔ` replace `q`, `x` and `v` on the QWERTY footprint, so those
Latin letters are the last option in the strip of the key that took their
place: hold `ɛ` → `q`, `ŋ` → `x`, `ɔ` → `v`.

The keyboard is registered as Ga (`gaa`, Ghana). Note that `ga` is the code for
Irish and must not be used.

| Base | Plain | Acute | Grave | Nasal | Nasal + acute | Nasal + grave |
| --- | --- | --- | --- | --- | --- | --- |
| i | i | í | ì | ĩ | ĩ́ | ĩ̀ |
| e | e | é | è | ẽ | ẽ́ | ẽ̀ |
| ɛ | ɛ | ɛ́ | ɛ̀ | ɛ̃ | ɛ̃́ | ɛ̃̀ |
| a | a | á | à | ã | ã́ | ã̀ |
| ɔ | ɔ | ɔ́ | ɔ̀ | ɔ̃ | ɔ̃́ | ɔ̃̀ |
| o | o | ó | ò | õ | ṍ | õ̀ |
| u | u | ú | ù | ũ | ṹ | ũ̀ |

Where Unicode has a precomposed letter it is used (`á`, `ã`, `ĩ`, `ṹ`).
Otherwise the combining tilde and/or tone mark follows the base letter. The
tilde always comes before the tone mark, which is the correct canonical order
for the dotted letters and for the open vowels ɛ and ɔ.

Shift applies to the whole strip: with shift on, the strip offers `Ɛ`, `Ɛ́`,
`Ɛ̀`, `Ɛ̃`, `Ɛ̃́`, `Ɛ̃̀`, and so on. Uppercase `Ɛ`, `Ɔ` and `Ŋ` are distinct Ga
letters, not decorative variants.

### Accessibility

- **Android / TalkBack:** every vowel exposes custom actions for each form, so
  the strip can be used without a sliding long-press gesture.
- **iOS / VoiceOver:** every vowel exposes "Type …" custom actions for each
  form and announces that intonation choices are available.

## Symbols

The first symbol page contains digits, common punctuation, `₵` (the Ghanaian
cedi sign), `&`, `@`, and quotation marks. The second page contains brackets,
braces, mathematical symbols, currency signs, smart quotes, an ellipsis and a
middle dot.

## Uppercase map

| Lowercase | Uppercase |
| --- | --- |
| a b c d e f g h i j k l m n o p | A B C D E F G H I J K L M N O P |
| r s t u w y z | R S T U W Y Z |
| ɛ | Ɛ |
| ɔ | Ɔ |
| ŋ | Ŋ |

The machine-readable version of this layout, including every key weight and
symbol page, is in [`shared/ga-layout.json`](../shared/ga-layout.json).
