package com.gakeyboard.ime

import android.content.Context

class KeyboardPreferences(context: Context) {

    private val preferences =
        context.applicationContext.getSharedPreferences(FILE_NAME, Context.MODE_PRIVATE)

    var themeMode: Int
        get() = preferences.getInt(KEY_THEME, THEME_SYSTEM)
        set(value) {
            preferences.edit().putInt(KEY_THEME, value).apply()
        }

    var soundEnabled: Boolean
        get() = preferences.getBoolean(KEY_SOUND, true)
        set(value) {
            preferences.edit().putBoolean(KEY_SOUND, value).apply()
        }

    var vibrationEnabled: Boolean
        get() = preferences.getBoolean(KEY_VIBRATION, true)
        set(value) {
            preferences.edit().putBoolean(KEY_VIBRATION, value).apply()
        }

    companion object {
        const val THEME_SYSTEM = 0
        const val THEME_DARK = 1
        const val THEME_LIGHT = 2

        private const val FILE_NAME = "ga_keyboard_preferences"
        private const val KEY_THEME = "theme"
        private const val KEY_SOUND = "sound"
        private const val KEY_VIBRATION = "vibration"
    }
}
