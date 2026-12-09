package com.gakeyboard.ime.keyboard

import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import com.gakeyboard.ime.KeyboardPreferences

data class KeyboardPalette(
    val isDark: Boolean,
    val background: Int,
    val keyBackground: Int,
    val specialKeyBackground: Int,
    val keyPressed: Int,
    val specialKeyPressed: Int,
    val accent: Int,
    val accentSelected: Int,
    val keyText: Int,
    val secondaryText: Int,
    val previewBackground: Int,
    val previewBorder: Int,
    val previewText: Int
)

object KeyboardThemes {

    val Dark = KeyboardPalette(
        isDark = true,
        background = Color.rgb(31, 31, 31),
        keyBackground = Color.rgb(74, 74, 74),
        specialKeyBackground = Color.rgb(58, 58, 58),
        keyPressed = Color.rgb(105, 105, 105),
        specialKeyPressed = Color.rgb(84, 84, 84),
        accent = Color.rgb(41, 168, 224),
        accentSelected = Color.rgb(105, 205, 244),
        keyText = Color.rgb(247, 247, 247),
        secondaryText = Color.rgb(196, 196, 196),
        previewBackground = Color.rgb(92, 92, 92),
        previewBorder = Color.rgb(120, 120, 120),
        previewText = Color.WHITE
    )

    val Light = KeyboardPalette(
        isDark = false,
        background = Color.rgb(213, 218, 225),
        keyBackground = Color.WHITE,
        specialKeyBackground = Color.rgb(184, 191, 201),
        keyPressed = Color.rgb(207, 216, 226),
        specialKeyPressed = Color.rgb(158, 168, 181),
        accent = Color.rgb(11, 121, 174),
        accentSelected = Color.rgb(55, 165, 214),
        keyText = Color.rgb(17, 18, 20),
        secondaryText = Color.rgb(71, 78, 88),
        previewBackground = Color.WHITE,
        previewBorder = Color.rgb(154, 164, 176),
        previewText = Color.rgb(17, 18, 20)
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
