package com.gakeyboard.ime

import android.Manifest
import android.animation.ObjectAnimator
import android.animation.ValueAnimator
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.view.View
import android.widget.Toast
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import com.gakeyboard.ime.databinding.ActivityVoiceInputBinding

class VoiceInputActivity : AppCompatActivity(), RecognitionListener {

    private lateinit var binding: ActivityVoiceInputBinding
    private var recognizer: SpeechRecognizer? = null
    private var micAnimator: ObjectAnimator? = null
    private var delivered = false

    private val permissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) {
            beginListening()
        } else {
            showPermissionDenied()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        binding = ActivityVoiceInputBinding.inflate(layoutInflater)
        setContentView(binding.root)
        binding.root.setOnClickListener { finish() }

        binding.cancelVoiceButton.setOnClickListener { finish() }
        binding.retryVoiceButton.setOnClickListener { beginListening() }
        binding.openSettingsButton.setOnClickListener { openAppSettings() }

        if (hasMicrophonePermission()) {
            beginListening()
        } else {
            requestMicrophonePermission()
        }
    }

    private fun beginListening() {
        if (!hasMicrophonePermission()) {
            requestMicrophonePermission()
            return
        }

        if (!SpeechRecognizer.isRecognitionAvailable(this)) {
            stopMicPulse()
            showError(getString(R.string.voice_unavailable), showSettings = false)
            return
        }

        delivered = false
        recognizer?.destroy()
        recognizer = SpeechRecognizer.createSpeechRecognizer(this).apply {
            setRecognitionListener(this@VoiceInputActivity)
        }

        binding.voiceActivityStatus.text = getString(R.string.voice_listening)
        binding.voiceTranscript.text = ""
        binding.voiceTranscript.visibility = View.GONE
        binding.retryVoiceButton.visibility = View.GONE
        binding.openSettingsButton.visibility = View.GONE
        startMicPulse()

        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(
                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
            )
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, false)
        }

        runCatching { recognizer?.startListening(intent) }
            .onFailure {
                stopMicPulse()
                showError(getString(R.string.voice_generic_error), showSettings = false)
            }
    }

    private fun deliverResult(text: String) {
        if (delivered) return
        delivered = true

        val intent = Intent(ACTION_VOICE_RESULT)
            .setPackage(packageName)
            .putExtra(EXTRA_VOICE_TEXT, text)
        sendBroadcast(intent)

        recognizer?.stopListening()
        finish()
    }

    private fun requestMicrophonePermission() {
        binding.voiceActivityStatus.text = getString(R.string.voice_permission_rationale)
        permissionLauncher.launch(Manifest.permission.RECORD_AUDIO)
    }

    private fun showPermissionDenied() {
        stopMicPulse()
        binding.voiceActivityStatus.text = getString(R.string.voice_permission_denied)
        binding.voiceTranscript.visibility = View.GONE
        binding.retryVoiceButton.visibility = View.VISIBLE
        binding.openSettingsButton.visibility = View.VISIBLE
    }

    private fun showError(message: String, showSettings: Boolean) {
        stopMicPulse()
        binding.voiceActivityStatus.text = message
        binding.retryVoiceButton.visibility = View.VISIBLE
        binding.openSettingsButton.visibility = if (showSettings) View.VISIBLE else View.GONE
    }

    private fun startMicPulse() {
        micAnimator?.cancel()
        micAnimator = ObjectAnimator.ofFloat(binding.voiceIcon, View.ALPHA, 0.45f, 1f).apply {
            duration = 650L
            repeatCount = ValueAnimator.INFINITE
            repeatMode = ValueAnimator.REVERSE
            start()
        }
    }

    private fun stopMicPulse() {
        micAnimator?.cancel()
        micAnimator = null
        binding.voiceIcon.alpha = 1f
    }

    private fun hasMicrophonePermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun openAppSettings() {
        try {
            startActivity(
                Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.parse("package:$packageName")
                )
            )
        } catch (exception: Exception) {
            Toast.makeText(this, R.string.voice_generic_error, Toast.LENGTH_SHORT).show()
        }
    }

    override fun onDestroy() {
        stopMicPulse()
        recognizer?.destroy()
        recognizer = null
        super.onDestroy()
    }

    override fun onReadyForSpeech(params: Bundle?) {
        binding.voiceActivityStatus.text = getString(R.string.voice_listening)
    }

    override fun onBeginningOfSpeech() = Unit

    override fun onRmsChanged(rmsdB: Float) = Unit

    override fun onBufferReceived(buffer: ByteArray?) = Unit

    override fun onEndOfSpeech() {
        binding.voiceActivityStatus.text = getString(R.string.voice_processing)
    }

    override fun onError(error: Int) {
        stopMicPulse()

        when (error) {
            SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> showPermissionDenied()
            SpeechRecognizer.ERROR_NO_MATCH,
            SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> showError(
                getString(R.string.voice_no_match),
                showSettings = false
            )
            SpeechRecognizer.ERROR_NETWORK,
            SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> showError(
                getString(R.string.voice_network_error),
                showSettings = false
            )
            else -> showError(
                getString(R.string.voice_generic_error),
                showSettings = false
            )
        }
    }

    override fun onResults(results: Bundle?) {
        stopMicPulse()
        val text = results
            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            ?.firstOrNull()
            ?.trim()
            .orEmpty()

        if (text.isEmpty()) {
            showError(getString(R.string.voice_no_match), showSettings = false)
        } else {
            deliverResult(text)
        }
    }

    override fun onPartialResults(partialResults: Bundle?) {
        val text = partialResults
            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            ?.firstOrNull()
            ?.trim()
            .orEmpty()

        if (text.isNotEmpty()) {
            binding.voiceTranscript.text = text
            binding.voiceTranscript.visibility = View.VISIBLE
        }
    }

    override fun onEvent(eventType: Int, params: Bundle?) = Unit

    companion object {
        const val ACTION_VOICE_RESULT = "com.gakeyboard.ime.action.VOICE_RESULT"
        const val EXTRA_VOICE_TEXT = "voice_text"
    }
}
