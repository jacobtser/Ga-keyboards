package com.gakeyboard.ime

import com.gakeyboard.ime.keyboard.GaCharacters
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class GaCharactersTest {

    private val expectedVariants = linkedMapOf(
        "i" to listOf("i", "í", "ì", "ĩ", "ĩ\u0301", "ĩ\u0300"),
        "e" to listOf("e", "é", "è", "ẽ", "ẽ\u0301", "ẽ\u0300"),
        "ɛ" to listOf("ɛ", "ɛ\u0301", "ɛ\u0300", "ɛ\u0303", "ɛ\u0303\u0301", "ɛ\u0303\u0300"),
        "a" to listOf("a", "á", "à", "ã", "ã\u0301", "ã\u0300"),
        "ɔ" to listOf("ɔ", "ɔ\u0301", "ɔ\u0300", "ɔ\u0303", "ɔ\u0303\u0301", "ɔ\u0303\u0300"),
        "o" to listOf("o", "ó", "ò", "õ", "õ\u0301", "õ\u0300"),
        "u" to listOf("u", "ú", "ù", "ũ", "ṹ", "ũ\u0300")
    )

    @Test
    fun `all requested vowels are present in order`() {
        assertEquals(expectedVariants.keys.toList(), GaCharacters.VOWEL_BASES)
    }

    @Test
    fun `every intonation variant is present`() {
        expectedVariants.forEach { (base, variants) ->
            assertEquals("Variants for $base", variants, GaCharacters.lowercaseVariants(base))
        }
    }

    @Test
    fun `every variant is unique`() {
        val all = expectedVariants.values.flatten()
        assertEquals(all.size, all.toSet().size)
    }

    @Test
    fun `uppercase preserves combining marks`() {
        assertEquals("Ɛ", GaCharacters.uppercase("ɛ"))
        assertEquals("Ɔ", GaCharacters.uppercase("ɔ"))
        assertEquals("Ŋ", GaCharacters.uppercase("ŋ"))
        assertEquals("Ɛ̃́", GaCharacters.uppercase("ɛ\u0303\u0301"))
        assertEquals("Ɔ̃̀", GaCharacters.uppercase("ɔ\u0303\u0300"))
        assertEquals("Ĩ́", GaCharacters.uppercase("ĩ\u0301"))
        assertEquals("Ṹ", GaCharacters.uppercase("ṹ"))
    }

    @Test
    fun `uppercase vowel variants keep six forms`() {
        val upper = GaCharacters.variantsFor("ɔ", uppercase = true)
        assertEquals(6, upper.size)
        assertEquals("Ɔ", upper[0])
        assertEquals("Ɔ̃́", upper[4])
        assertTrue(GaCharacters.isVowel("ɔ"))
        assertTrue(!GaCharacters.isVowel("ŋ"))
    }

    @Test
    fun `replaced QWERTY letters are reachable from the Ga key that took their place`() {
        assertEquals("q", GaCharacters.popupVariants("ɛ", uppercase = false).last())
        assertEquals("V", GaCharacters.popupVariants("ɔ", uppercase = true).last())
        assertEquals(listOf("ŋ", "x"), GaCharacters.popupVariants("ŋ", uppercase = false))
        assertEquals(listOf("Ŋ", "X"), GaCharacters.popupVariants("ŋ", uppercase = true))
        assertEquals(GaCharacters.variantsFor("a", uppercase = false), GaCharacters.popupVariants("a", uppercase = false))
        org.junit.Assert.assertTrue(GaCharacters.hasPopup("ŋ"))
        org.junit.Assert.assertFalse(GaCharacters.hasPopup("z"))
    }
}
