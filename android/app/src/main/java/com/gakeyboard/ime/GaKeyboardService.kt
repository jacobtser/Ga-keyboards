package com.gakeyboard.ime

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.inputmethodservice.InputMethodService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.text.InputType
import android.view.KeyEvent
import android.view.View
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import androidx.core.content.ContextCompat
import com.gakeyboard.ime.keyboard.KeyboardPage
import com.gakeyboard.ime.keyboard.KeyboardThemes
import com.gakeyboard.ime.keyboard.KeyboardView
import com.gakeyboard.ime.keyboard.TextEditing

class GaKeyboardService : InputMethodService(), KeyboardView.Listener {

    private lateinit var keyboardView: KeyboardView
    private lateinit var preferences: KeyboardPreferences
    private val handler = Handler(Looper.getMainLooper())

    private var lastSpaceTapAt = 0L
    private var spaceArmed = false
    private var voiceReceiverRegistered = false
    private var pendingVoiceText: String? = null

    private val voiceResultReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action != VoiceInputActivity.ACTION_VOICE_RESULT) return
            val text = intent.getStringExtra(VoiceInputActivity.EXTRA_VOICE_TEXT)
                ?.trim()
                .orEmpty()
            if (text.isEmpty()) return

            // The voice dialog still owns the focus when the result arrives, so
            // the input connection is not usable yet. Hold the text until the
            // keyboard is shown in the target app again.
            pendingVoiceText = text
            // requestShowSelf exists from Android 9. On older versions the text
            // is committed when the user returns to the field (onStartInputView).
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                handler.postDelayed({ requestShowSelf(0) }, 150L)
            }
            schedulePendingVoiceCommit()
        }
    }

    override fun onCreate() {
        super.onCreate()
        preferences = KeyboardPreferences(this)
        ContextCompat.registerReceiver(
            this,
            voiceResultReceiver,
            IntentFilter(VoiceInputActivity.ACTION_VOICE_RESULT),
            ContextCompat.RECEIVER_NOT_EXPORTED
        )
        voiceReceiverRegistered = true
    }

    override fun onCreateInputView(): View {
        keyboardView = KeyboardView(this).apply {
            listener = this@GaKeyboardService
        }
        applyPreferences()
        return keyboardView
    }

    override fun onStartInput(info: EditorInfo?, restarting: Boolean) {
        super.onStartInput(info, restarting)
        spaceArmed = false
    }

    override fun onStartInputView(info: EditorInfo?, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        applyPreferences()
        keyboardView.beginInput(initialPageFor(info))
        keyboardView.setReturnLabel(returnLabelFor(info))
        spaceArmed = false
        lastSpaceTapAt = 0L
        commitPendingVoiceText(force = true)
        updateShiftState()
    }

    override fun onUpdateSelection(
        oldSelStart: Int,
        oldSelEnd: Int,
        newSelStart: Int,
        newSelEnd: Int,
        candidatesStart: Int,
        candidatesEnd: Int
    ) {
        super.onUpdateSelection(
            oldSelStart,
            oldSelEnd,
            newSelStart,
            newSelEnd,
            candidatesStart,
            candidatesEnd
        )
        if (::keyboardView.isInitialized) {
            updateShiftState()
        }
    }

    override fun onConfigurationChanged(newConfig: android.content.res.Configuration) {
        super.onConfigurationChanged(newConfig)
        if (::keyboardView.isInitialized) {
            applyPreferences()
        }
    }

    override fun onFinishInputView(finishingInput: Boolean) {
        super.onFinishInputView(finishingInput)
        spaceArmed = false
    }

    override fun onEvaluateFullscreenMode(): Boolean = false

    override fun onComputeInsets(outInsets: Insets) {
        super.onComputeInsets(outInsets)
        if (isInputViewShown) {
            outInsets.contentTopInsets = outInsets.visibleTopInsets
        }
    }

    override fun onDestroy() {
        if (voiceReceiverRegistered) {
            unregisterReceiver(voiceResultReceiver)
            voiceReceiverRegistered = false
        }
        handler.removeCallbacksAndMessages(null)
        super.onDestroy()
    }

    override fun onTextCommitted(text: String) {
        val inputConnection = currentInputConnection ?: return
        inputConnection.commitText(text, 1)
        spaceArmed = false
        updateShiftState()
    }

    override fun onDelete() {
        val inputConnection = currentInputConnection ?: return

        val selection = inputConnection.getSelectedText(0)
        if (!selection.isNullOrEmpty()) {
            inputConnection.commitText("", 1)
            spaceArmed = false
            updateShiftState()
            return
        }

        val before = inputConnection.getTextBeforeCursor(32, 0)
        if (before.isNullOrEmpty()) {
            // Nothing visible before the cursor: send a real DEL key so chips,
            // terminals and some web fields can handle it themselves.
            sendDownUpKeyEvents(KeyEvent.KEYCODE_DEL)
        } else {
            inputConnection.deleteSurroundingText(TextEditing.trailingClusterLength(before).coerceAtLeast(1), 0)
        }
        spaceArmed = false
        updateShiftState()
    }

    override fun onSpace() {
        val inputConnection = currentInputConnection ?: return
        val now = SystemClock.uptimeMillis()

        val isDoubleTap = spaceArmed && now - lastSpaceTapAt <= DOUBLE_SPACE_WINDOW_MS
        if (isDoubleTap && allowsDoubleSpacePeriod() &&
            TextEditing.endsWordThenSpace(inputConnection.getTextBeforeCursor(DOUBLE_SPACE_CONTEXT, 0))
        ) {
            inputConnection.deleteSurroundingText(1, 0)
            inputConnection.commitText(". ", 1)
            spaceArmed = false
        } else {
            inputConnection.commitText(" ", 1)
            spaceArmed = true
        }

        lastSpaceTapAt = now
        updateShiftState()
    }

    override fun onReturn() {
        val inputConnection = currentInputConnection ?: return
        val editorInfo = currentInputEditorInfo
        val imeOptions = editorInfo?.imeOptions ?: 0
        val action = imeOptions and EditorInfo.IME_MASK_ACTION
        val noEnterAction = imeOptions and EditorInfo.IME_FLAG_NO_ENTER_ACTION != 0

        if (!noEnterAction &&
            action != EditorInfo.IME_ACTION_NONE &&
            action != EditorInfo.IME_ACTION_UNSPECIFIED
        ) {
            inputConnection.performEditorAction(action)
        } else {
            // A real Enter key event, so chat apps and single-line fields can react.
            sendKeyChar('\n')
        }

        spaceArmed = false
        updateShiftState()
    }

    override fun onGlobe() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P &&
            shouldOfferSwitchingToNextInputMethod()
        ) {
            switchToNextInputMethod(false)
            return
        }
        showInputMethodPicker()
    }

    override fun onGlobeLongPress() {
        showInputMethodPicker()
    }

    override fun onMic() {
        val intent = Intent(this, VoiceInputActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }

    private fun schedulePendingVoiceCommit() {
        PENDING_VOICE_COMMIT_DELAYS_MS.forEach { delay ->
            handler.postDelayed({ commitPendingVoiceText(force = false) }, delay)
        }
    }

    private fun commitPendingVoiceText(force: Boolean) {
        if (pendingVoiceText == null) return
        if (!force && !isInputViewShown) return
        val inputConnection = currentInputConnection ?: return

        val text = pendingVoiceText ?: return
        val committed = inputConnection.commitText(text, 1)
        if (committed) {
            pendingVoiceText = null
        }
        spaceArmed = false
        updateShiftState()
    }

    private fun showInputMethodPicker() {
        val inputMethodManager = getSystemService(InputMethodManager::class.java)
        inputMethodManager?.showInputMethodPicker()
    }

    private fun applyPreferences() {
        val palette = KeyboardThemes.resolve(this, preferences.themeMode)
        keyboardView.applyPalette(palette)
        keyboardView.setSoundEnabled(preferences.soundEnabled)
        keyboardView.setVibrationEnabled(preferences.vibrationEnabled)
    }

    private fun updateShiftState() {
        if (!::keyboardView.isInitialized) return
        val inputConnection = currentInputConnection ?: return

        // Capitalise only when the field asks for it (never in email, URL or
        // password fields); the caps flags in inputType are the request mask.
        val inputType = currentInputEditorInfo?.inputType ?: InputType.TYPE_NULL
        val capsMode = if (inputType == InputType.TYPE_NULL) 0 else inputConnection.getCursorCapsMode(inputType)
        keyboardView.setAutoShift(capsMode != 0)
    }

    private fun allowsDoubleSpacePeriod(): Boolean {
        val inputType = currentInputEditorInfo?.inputType ?: return false
        if (inputType and InputType.TYPE_MASK_CLASS != InputType.TYPE_CLASS_TEXT) return false
        return (inputType and InputType.TYPE_MASK_VARIATION) !in NO_PERIOD_VARIATIONS
    }

    private fun initialPageFor(info: EditorInfo?): KeyboardPage =
        when ((info?.inputType ?: 0) and InputType.TYPE_MASK_CLASS) {
            InputType.TYPE_CLASS_NUMBER,
            InputType.TYPE_CLASS_PHONE,
            InputType.TYPE_CLASS_DATETIME -> KeyboardPage.SYMBOLS
            else -> KeyboardPage.LETTERS
        }

    private fun returnLabelFor(info: EditorInfo?): String {
        val options = info?.imeOptions ?: 0
        if (options and EditorInfo.IME_FLAG_NO_ENTER_ACTION != 0) return "return"

        return when (options and EditorInfo.IME_MASK_ACTION) {
            EditorInfo.IME_ACTION_GO -> "go"
            EditorInfo.IME_ACTION_SEARCH -> "search"
            EditorInfo.IME_ACTION_SEND -> "send"
            EditorInfo.IME_ACTION_NEXT -> "next"
            EditorInfo.IME_ACTION_DONE -> "done"
            EditorInfo.IME_ACTION_PREVIOUS -> "previous"
            else -> "return"
        }
    }

    private companion object {
        const val DOUBLE_SPACE_WINDOW_MS = 400L
        const val DOUBLE_SPACE_CONTEXT = 8
        val NO_PERIOD_VARIATIONS = setOf(
            InputType.TYPE_TEXT_VARIATION_PASSWORD,
            InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD,
            InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD,
            InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS,
            InputType.TYPE_TEXT_VARIATION_WEB_EMAIL_ADDRESS,
            InputType.TYPE_TEXT_VARIATION_URI
        )
        val PENDING_VOICE_COMMIT_DELAYS_MS = longArrayOf(400L, 900L, 1600L, 2600L)
    }
}
