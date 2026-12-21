package com.gakeyboard.ime.keyboard

/**
 * Helpers for editing text one user-perceived character at a time. In Ga a
 * single letter can be several code units long (for example ɛ̃́), so deleting
 * only the final code unit would leave a stray combining mark behind.
 */
object TextEditing {

    fun isCombining(codePoint: Int): Boolean {
        return when (Character.getType(codePoint).toInt()) {
            Character.NON_SPACING_MARK.toInt(),
            Character.ENCLOSING_MARK.toInt(),
            Character.COMBINING_SPACING_MARK.toInt() -> true
            else -> codePoint == 0x200D ||
                codePoint in 0xFE00..0xFE0F ||
                codePoint in 0xE0100..0xE01EF
        }
    }

    /**
     * Counts the UTF-16 units that make up the last grapheme cluster in [text].
     * A cluster is a base code point followed by any combining marks.
     */
    fun trailingClusterLength(text: CharSequence): Int {
        if (text.isEmpty()) return 0

        var index = text.length
        var count = 0

        // Consume trailing combining marks first.
        while (index > 0) {
            val codePoint = Character.codePointBefore(text, index)
            if (!isCombining(codePoint)) break
            val length = Character.charCount(codePoint)
            index -= length
            count += length
        }

        // Then consume one base code point (possibly a surrogate pair).
        if (index > 0) {
            val codePoint = Character.codePointBefore(text, index)
            count += Character.charCount(codePoint)
        }

        return count
    }

    /**
     * True when [text] ends with a word (letter, digit or accented letter)
     * followed by one space, so a second space should become ". ".
     */
    fun endsWordThenSpace(text: CharSequence?): Boolean {
        if (text == null || text.length < 2 || text[text.length - 1] != ' ') return false
        val beforeSpace = text.subSequence(0, text.length - 1)
        val clusterLength = trailingClusterLength(beforeSpace)
        if (clusterLength == 0) return false
        val base = Character.codePointAt(beforeSpace, beforeSpace.length - clusterLength)
        return Character.isLetterOrDigit(base)
    }
}
