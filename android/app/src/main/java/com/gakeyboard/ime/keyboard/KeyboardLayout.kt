package com.gakeyboard.ime.keyboard

enum class KeyAction {
    CHARACTER,
    SHIFT,
    DELETE,
    SPACE,
    RETURN,
    GLOBE,
    MIC,
    TO_SYMBOLS,
    TO_MORE_SYMBOLS,
    TO_LETTERS
}

enum class KeyIcon {
    NONE,
    SHIFT,
    DELETE,
    GLOBE,
    MIC
}

data class Key(
    val action: KeyAction,
    val character: String? = null,
    val label: String? = null,
    val weight: Float = 1f,
    val icon: KeyIcon = KeyIcon.NONE
)

data class KeyRow(
    val keys: List<Key>,
    val inset: Float = 0f
)

enum class KeyboardPage {
    LETTERS,
    SYMBOLS,
    MORE_SYMBOLS
}

/**
 * The layout follows the supplied Ga mock-up: the Ga alphabet is mapped onto
 * a familiar QWERTY footprint, with ɛ, ŋ and ɔ taking the unused q, x and v
 * positions.
 */
object KeyboardLayouts {

    fun rows(page: KeyboardPage): List<KeyRow> = when (page) {
        KeyboardPage.LETTERS -> letterRows()
        KeyboardPage.SYMBOLS -> symbolRows()
        KeyboardPage.MORE_SYMBOLS -> moreSymbolRows()
    }

    private fun letterRows(): List<KeyRow> {
        val rowOne = KeyRow(
            keys = listOf(
                character("ɛ"), character("w"), character("e"), character("r"),
                character("t"), character("y"), character("u"), character("i"),
                character("o"), character("p")
            )
        )

        val rowTwo = KeyRow(
            keys = listOf(
                character("a"), character("s"), character("d"), character("f"),
                character("g"), character("h"), character("j"), character("k"),
                character("l")
            ),
            inset = 0.5f
        )

        val rowThree = KeyRow(
            keys = listOf(
                Key(KeyAction.SHIFT, icon = KeyIcon.SHIFT),
                character("z"),
                character("ŋ"),
                character("c"),
                character("ɔ"),
                character("b"),
                character("n"),
                character("m"),
                Key(KeyAction.DELETE, icon = KeyIcon.DELETE)
            ),
            inset = 0.5f
        )

        return listOf(rowOne, rowTwo, rowThree, utilityRow(toLetters = false))
    }

    private fun symbolRows(): List<KeyRow> = listOf(
        KeyRow(
            keys = listOf("1", "2", "3", "4", "5", "6", "7", "8", "9", "0")
                .map(::character)
        ),
        KeyRow(
            keys = listOf("-", "/", ":", ";", "(", ")", "₵", "&", "@", "\"")
                .map(::character)
        ),
        KeyRow(
            keys = listOf(
                Key(KeyAction.TO_MORE_SYMBOLS, label = "#+=", weight = 1.5f),
                character("."),
                character(","),
                character("?"),
                character("!"),
                character("'"),
                character("\""),
                character("~"),
                Key(KeyAction.DELETE, icon = KeyIcon.DELETE, weight = 1.5f)
            )
        ),
        utilityRow(toLetters = true)
    )

    private fun moreSymbolRows(): List<KeyRow> = listOf(
        KeyRow(
            keys = listOf("[", "]", "{", "}", "#", "%", "^", "*", "+", "=")
                .map(::character)
        ),
        KeyRow(
            keys = listOf("_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•")
                .map(::character)
        ),
        KeyRow(
            keys = listOf(
                Key(KeyAction.TO_SYMBOLS, label = "123", weight = 1.5f),
                character("“"),
                character("”"),
                character("‘"),
                character("’"),
                character("…"),
                character("—"),
                character("·"),
                Key(KeyAction.DELETE, icon = KeyIcon.DELETE, weight = 1.5f)
            )
        ),
        utilityRow(toLetters = true)
    )

    private fun utilityRow(toLetters: Boolean): KeyRow = KeyRow(
        keys = listOf(
            Key(
                action = if (toLetters) KeyAction.TO_LETTERS else KeyAction.TO_SYMBOLS,
                label = if (toLetters) "ABC" else "123",
                weight = 1.3f
            ),
            Key(KeyAction.GLOBE, icon = KeyIcon.GLOBE),
            Key(KeyAction.MIC, icon = KeyIcon.MIC),
            Key(KeyAction.SPACE, label = "space", weight = 4.7f),
            Key(KeyAction.RETURN, label = "return", weight = 2f)
        )
    )

    private fun character(value: String) = Key(KeyAction.CHARACTER, character = value)
}
