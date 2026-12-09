package com.gakeyboard.ime

import com.gakeyboard.ime.keyboard.TextEditing
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TextEditingTest {

    @Test
    fun `empty text has no cluster`() {
        assertEquals(0, TextEditing.trailingClusterLength(""))
    }

    @Test
    fun `plain letters are one unit`() {
        assertEquals(1, TextEditing.trailingClusterLength("Ga"))
    }

    @Test
    fun `precomposed nasal letter and tone are one cluster`() {
        assertEquals(2, TextEditing.trailingClusterLength("aẽ\u0301"))
    }

    @Test
    fun `ga letter with two combining marks is one cluster`() {
        assertEquals(3, TextEditing.trailingClusterLength("aɛ\u0303\u0301"))
    }

    @Test
    fun `surrogate pairs count as two code units`() {
        assertEquals(2, TextEditing.trailingClusterLength("a😀"))
    }

    @Test
    fun `base plus standalone combining mark is one cluster`() {
        assertEquals(2, TextEditing.trailingClusterLength("a\u0301"))
    }

    @Test
    fun `a lone combining mark is removable`() {
        assertEquals(1, TextEditing.trailingClusterLength("\u0301"))
    }

    @Test
    fun `double space after a word becomes a full stop`() {
        assertTrue(TextEditing.endsWordThenSpace("Ojekoo "))
        assertTrue(TextEditing.endsWordThenSpace("2026 "))
        assertTrue(TextEditing.endsWordThenSpace("lɛ̃́ "))
    }

    @Test
    fun `double space is left alone after punctuation, spaces or nothing`() {
        assertFalse(TextEditing.endsWordThenSpace("What? "))
        assertFalse(TextEditing.endsWordThenSpace("Hi. "))
        assertFalse(TextEditing.endsWordThenSpace("  "))
        assertFalse(TextEditing.endsWordThenSpace(" "))
        assertFalse(TextEditing.endsWordThenSpace("word"))
        assertFalse(TextEditing.endsWordThenSpace(null))
    }
}
