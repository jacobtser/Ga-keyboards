package com.gakeyboard.ime

import android.Manifest
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.provider.Settings
import android.view.View
import android.view.inputmethod.InputMethodManager
import android.widget.Toast
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import com.gakeyboard.ime.databinding.ActivitySetupBinding
import com.google.android.material.color.MaterialColors
import com.google.android.material.R as MaterialR

class SetupActivity : AppCompatActivity() {

    private lateinit var binding: ActivitySetupBinding
    private lateinit var preferences: KeyboardPreferences

    private val micPermissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        refreshVoicePermission()
        if (!granted) {
            Toast.makeText(this, R.string.voice_permission_denied, Toast.LENGTH_LONG).show()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        binding = ActivitySetupBinding.inflate(layoutInflater)
        setContentView(binding.root)

        preferences = KeyboardPreferences(this)

        binding.enableButton.setOnClickListener {
            openInputMethodSettings()
        }

        binding.selectButton.setOnClickListener {
            getSystemService(InputMethodManager::class.java)?.showInputMethodPicker()
        }

        binding.tryKeyboardButton.setOnClickListener {
            focusTestField()
        }

        binding.voiceStatus.setOnClickListener {
            if (!hasMicrophonePermission()) {
                micPermissionLauncher.launch(Manifest.permission.RECORD_AUDIO)
            }
        }

        binding.micPermissionButton.setOnClickListener {
            micPermissionLauncher.launch(Manifest.permission.RECORD_AUDIO)
        }

        setUpSettings()
    }

    override fun onResume() {
        super.onResume()
        refreshSetupStatus()
        refreshVoicePermission()
    }

    private fun setUpSettings() {
        binding.soundSwitch.isChecked = preferences.soundEnabled
        binding.vibrationSwitch.isChecked = preferences.vibrationEnabled

        binding.soundSwitch.setOnCheckedChangeListener { _, checked ->
            preferences.soundEnabled = checked
        }
        binding.vibrationSwitch.setOnCheckedChangeListener { _, checked ->
            preferences.vibrationEnabled = checked
        }

        val selectedTheme = when (preferences.themeMode) {
            KeyboardPreferences.THEME_DARK -> R.id.themeDarkButton
            KeyboardPreferences.THEME_LIGHT -> R.id.themeLightButton
            else -> R.id.themeSystemButton
        }
        binding.themeGroup.check(selectedTheme)
        binding.themeGroup.addOnButtonCheckedListener { _, checkedId, isChecked ->
            if (!isChecked) return@addOnButtonCheckedListener
            preferences.themeMode = when (checkedId) {
                R.id.themeDarkButton -> KeyboardPreferences.THEME_DARK
                R.id.themeLightButton -> KeyboardPreferences.THEME_LIGHT
                else -> KeyboardPreferences.THEME_SYSTEM
            }
        }
    }

    private fun refreshSetupStatus() {
        val enabled = isKeyboardEnabled()
        val selected = isKeyboardSelected()

        binding.statusEnabled.text = getString(
            if (enabled) R.string.status_enabled_ok else R.string.status_enabled
        )
        binding.enableButton.text = getString(
            if (enabled) R.string.action_enabled else R.string.action_enable
        )
        binding.enableButton.isEnabled = !enabled

        binding.statusSelected.text = getString(
            when {
                selected -> R.string.status_selected_ok
                enabled -> R.string.status_selected_other
                else -> R.string.status_selected
            }
        )
        binding.selectButton.text = getString(
            if (selected) R.string.action_selected else R.string.action_choose
        )
        binding.selectButton.isEnabled = !selected

        val primary = MaterialColors.getColor(binding.statusEnabled, MaterialR.attr.colorPrimary)
        val normal = MaterialColors.getColor(binding.statusEnabled, MaterialR.attr.colorOnSurface)
        binding.statusEnabled.setTextColor(if (enabled) primary else normal)
        binding.statusSelected.setTextColor(if (selected) primary else normal)
    }

    private fun refreshVoicePermission() {
        val granted = hasMicrophonePermission()
        binding.voiceStatus.text = getString(
            if (granted) R.string.voice_granted else R.string.voice_not_granted
        )
        binding.micPermissionButton.visibility = if (granted) View.GONE else View.VISIBLE

        val primary = MaterialColors.getColor(binding.voiceStatus, MaterialR.attr.colorPrimary)
        val normal = MaterialColors.getColor(binding.voiceStatus, MaterialR.attr.colorOnSurface)
        binding.voiceStatus.setTextColor(if (granted) primary else normal)
    }

    private fun hasMicrophonePermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
    }

    /**
     * Android 14+ (targetSdk 34) blocks normal apps from reading some
     * input-method Settings.Secure keys. Instead of reading the setting,
     * ask the InputMethodManager for the enabled/selected IMEs.
     */
    private fun isKeyboardEnabled(): Boolean {
        val imm = getSystemService(InputMethodManager::class.java) ?: return false
        return imm.enabledInputMethodList.any { it.packageName == packageName }
    }

    private fun isKeyboardSelected(): Boolean {
        val selected = runCatching {
            Settings.Secure.getString(contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD)
        }.getOrNull() ?: return false
        val component = ComponentName.unflattenFromString(selected) ?: return false
        return component.packageName == packageName
    }

    private fun isOurIme(flattenedComponent: String): Boolean {
        val component = ComponentName.unflattenFromString(flattenedComponent) ?: return false
        return component.packageName == packageName &&
            component.className == GaKeyboardService::class.java.name
    }

    private fun focusTestField() {
        binding.demoField.requestFocus()
        binding.demoField.postDelayed({
            getSystemService(InputMethodManager::class.java)
                ?.showSoftInput(binding.demoField, InputMethodManager.SHOW_IMPLICIT)
        }, 200L)
    }

    private fun openInputMethodSettings() {
        val intent = Intent(Settings.ACTION_INPUT_METHOD_SETTINGS)
        runCatching { startActivity(intent) }
            .onFailure {
                startActivity(Intent(Settings.ACTION_SETTINGS))
            }
    }
}
