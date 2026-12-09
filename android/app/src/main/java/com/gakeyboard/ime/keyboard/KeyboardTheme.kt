package com.gakeyboard.ime.keyboard

import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import com.gakeyboard.ime.KeyboardPreferences

/**
 * Colours for the "Kente" visual design: warm sand / charcoal surfaces, deep
 * kente green (light) or kente gold (dark) as the accent, and a gold marker
 * on every vowel that has an intonation strip.
 */
data class KeyboardPalette(
    val isDark: Boolean,
    val background: Int,
    val keyBackground: Int,
    val specialKeyBackground: Int,
    val keyPressed: Int,
    val specialKeyPressed: Int,
    val keyShadow: Int,
    val accent: Int,
    val accentSelected: Int,
    val onAccent: Int,
    val accentHint: Int,
    val keyText: Int,
    val secondaryText: Int,
    val previewBackground: Int,
    val previewBorder: Int,
    val previewText: Int
)

object KeyboardThemes {

    val Dark = KeyboardPalette(
        isDark = true,
        background = Color.rgb(20, 21, 18),
        keyBackground = Color.rgb(48, 49, 44),
        specialKeyBackground = Color.rgb(34, 35, 31),
        keyPressed = Color.rgb(74, 75, 67),
        specialKeyPressed = Color.rgb(60, 61, 54),
        keyShadow = Color.argb(200, 0, 0, 0),
        accent = Color.rgb(242, 177, 60),
        accentSelected = Color.rgb(255, 205, 110),
        onAccent = Color.rgb(36, 24, 0),
        accentHint = Color.rgb(242, 177, 60),
        keyText = Color.rgb(245, 242, 234),
        secondaryText = Color.rgb(189, 183, 169),
        previewBackground = Color.rgb(58, 59, 53),
        previewBorder = Color.rgb(86, 87, 78),
        previewText = Color.rgb(245, 242, 234)
    )

    val Light = KeyboardPalette(
        isDark = false,
        background = Color.rgb(232, 227, 217),
        keyBackground = Color.rgb(255, 253, 248),
        specialKeyBackground = Color.rgb(207, 198, 182),
        keyPressed = Color.rgb(236, 229, 216),
        specialKeyPressed = Color.rgb(185, 174, 155),
        keyShadow = Color.argb(110, 120, 108, 88),
        accent = Color.rgb(15, 107, 79),
        accentSelected = Color.rgb(19, 138, 102),
        onAccent = Color.WHITE,
        accentHint = Color.rgb(201, 140, 18),
        keyText = Color.rgb(27, 26, 23),
        secondaryText = Color.rgb(94, 87, 75),
        previewBackground = Color.rgb(255, 253, 248),
        previewBorder = Color.rgb(196, 187, 170),
        previewText = Color.rgb(27, 26, 23)
    )

    fun resolve(context: Context, themeMode: Int): KeyboardPalette {
        val dark = when (themeMode) {
            KeyboardPreferences.THEME_DARK -> true
            KeyboardPreferences.THEME_LIGHT -> false
            else -> (context.resources.configuration.uiMode and
                Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        }
        return if (dark) Dark else Light
    }
}
