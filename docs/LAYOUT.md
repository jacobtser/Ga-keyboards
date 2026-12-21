# Ga Keyboard layout

Both the Android and iOS keyboards use the same four-row letter layout. It puts
the 26 letters of the Ga alphabet (A B D E Ɛ F G H I J K L M N Ŋ O Ɔ P R S T U
V W Y Z) on a familiar QWERTY footprint. **c**, **q** and **x** are not Ga
letters, so the Ga letters **ɛ**, **ŋ** and **ɔ** take the q, x and c keys,
and **v** keeps its own key.

```
ɛ   w   e   r   t   y   u   i   o   p
  a   s   d   f   g   h   j   k   l
  ⇧   z   ŋ   ɔ   v   b   n   m   ⌫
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
Pressing and holding opens an accent strip above the key, with the plain form
right over your finger. Slide sideways to the form you want and release;
release without moving to keep the plain form, or drag well away to cancel.

Standard Ga spelling does not write tone, so everyday text uses the plain
vowels. The tone and nasal forms are there for teaching material,
dictionaries and linguistic writing.

`c`, `q` and `x` are not Ga letters, so they are the last option in the strip
of the key that took their place: hold `ɛ` → `q`, `ŋ` → `x`, `ɔ` → `c`.

## Digraphs and trigraphs

Ga writes several sounds with two or three letters. Hold the first letter to
type the whole cluster in one go:

| Hold | Strip |
| --- | --- |
| g | g · gb · gw |
| h | h · hw |
| j | j · jw |
| k | k · kp · kw |
| n | n · ny |
| ŋ | ŋ · ŋm · ŋw · x |
| s | s · sh · shw |
| t | t · ts · tsw |

With one-shot Shift the cluster is title case (`Gb`, `Ŋm`, `Tsw`); with caps
lock it is all caps (`GB`, `ŊM`, `TSW`). Typing the letters one at a time
works too.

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

- **Android / TalkBack:** every key with a strip (vowels and digraph keys)
  exposes custom actions for each form, so
  the strip can be used without a sliding long-press gesture.
- **iOS / VoiceOver:** every key with a strip exposes "Type …" custom actions for each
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
| r s t u v w y z | R S T U V W Y Z |
| ɛ | Ɛ |
| ɔ | Ɔ |
| ŋ | Ŋ |

The machine-readable version of this layout, including every key weight and
symbol page, is in [`shared/ga-layout.json`](../shared/ga-layout.json).
