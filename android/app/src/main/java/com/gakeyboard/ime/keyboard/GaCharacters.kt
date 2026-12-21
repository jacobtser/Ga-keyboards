package com.gakeyboard.ime.keyboard

/**
 * The complete Ga character set used by the keyboard.
 *
 * Every vowel has six forms: plain, acute (high tone), grave (low tone),
 * nasal, nasal + acute and nasal + grave. Where Unicode has a precomposed
 * letter we use it (á, ã, ĩ, ṹ); otherwise the combining mark is appended
 * (ɛ́, ɔ̃́, ...). Diacritics are stored in the order tilde then tone so the
 * rendered result is correct.
 */
object GaCharacters {

    val VOWEL_BASES: List<String> = listOf("i", "e", "ɛ", "a", "ɔ", "o", "u")

    private val lowerVariants: Map<String, List<String>> = linkedMapOf(
        "i" to listOf("i", "í", "ì", "ĩ", "ĩ\u0301", "ĩ\u0300"),
        "e" to listOf("e", "é", "è", "ẽ", "ẽ\u0301", "ẽ\u0300"),
        "ɛ" to listOf("ɛ", "ɛ\u0301", "ɛ\u0300", "ɛ\u0303", "ɛ\u0303\u0301", "ɛ\u0303\u0300"),
        "a" to listOf("a", "á", "à", "ã", "ã\u0301", "ã\u0300"),
        "ɔ" to listOf("ɔ", "ɔ\u0301", "ɔ\u0300", "ɔ\u0303", "ɔ\u0303\u0301", "ɔ\u0303\u0300"),
        "o" to listOf("o", "ó", "ò", "õ", "õ\u0301", "õ\u0300"),
        "u" to listOf("u", "ú", "ù", "ũ", "ṹ", "ũ\u0300")
    )

    private val upperBases: Map<Char, Char> = mapOf(
        'i' to 'I',
        'e' to 'E',
        'ɛ' to 'Ɛ',
        'a' to 'A',
        'ɔ' to 'Ɔ',
        'o' to 'O',
        'u' to 'U',
        'ŋ' to 'Ŋ'
    )

    fun isVowel(character: String): Boolean = lowerVariants.containsKey(character)

    fun variantsFor(base: String, uppercase: Boolean): List<String> {
        val variants = lowerVariants[base] ?: return listOf(base)
        return if (uppercase) variants.map(::uppercase) else variants
    }

    fun lowercaseVariants(base: String): List<String> = variantsFor(base, uppercase = false)

    /**
     * c, q and x are not part of the Ga alphabet, so ɛ, ŋ and ɔ take their
     * QWERTY keys (q, x and c). Each Latin letter is the last option in the
     * long-press strip of the key that replaced it, so email addresses, URLs
     * and loanwords stay typeable. v is a Ga letter and keeps its own key.
     */
    private val latinFallbacks: Map<String, String> = mapOf("ɛ" to "q", "ŋ" to "x", "ɔ" to "c")

    /**
     * Ga digraphs and trigraphs (gb, kp, ny, ŋm, ts, shw ...), offered in the
     * long-press strip of their first letter.
     */
    val DIGRAPHS: Map<String, List<String>> = linkedMapOf(
        "g" to listOf("gb", "gw"),
        "h" to listOf("hw"),
        "j" to listOf("jw"),
        "k" to listOf("kp", "kw"),
        "n" to listOf("ny"),
        "ŋ" to listOf("ŋm", "ŋw"),
        "s" to listOf("sh", "shw"),
        "t" to listOf("ts", "tsw"),
    )

    fun latinFallback(base: String): String? = latinFallbacks[base]

    /** True when holding the key opens a strip of alternatives. */
    fun hasPopup(base: String): Boolean =
        isVowel(base) || latinFallbacks.containsKey(base) || DIGRAPHS.containsKey(base)

    /**
     * Everything shown in the long-press strip: vowel forms (or the letter
     * itself), then Ga digraphs, then any Latin fallback. With shift on,
     * digraphs are title case (Gb); with caps lock they are all caps (GB).
     */
    fun popupVariants(base: String, uppercase: Boolean, allCaps: Boolean = false): List<String> {
        val caps = uppercase || allCaps
        val forms = if (isVowel(base)) variantsFor(base, caps) else listOf(if (caps) uppercase(base) else base)
        val digraphs = DIGRAPHS[base].orEmpty().map {
            when {
                allCaps -> uppercaseAll(it)
                uppercase -> uppercase(it)
                else -> it
            }
        }
        val fallback = latinFallbacks[base]?.let { if (caps) uppercase(it) else it }
        return forms + digraphs + listOfNotNull(fallback)
    }

    /** Uppercases every letter, keeping combining marks in place. */
    fun uppercaseAll(text: String): String =
        text.map { upperBases[it] ?: it.uppercaseChar() }.joinToString("")

    /**
     * Uppercases a Ga letter without disturbing combining marks. Kotlin's
     * locale-aware uppercase is deliberately avoided so the result is stable
     * on every device.
     */
    fun uppercase(text: String): String {
        if (text.isEmpty()) return text
        val first = text[0]
        val upper = upperBases[first] ?: first.uppercaseChar()
        return upper + text.substring(1)
    }
}
