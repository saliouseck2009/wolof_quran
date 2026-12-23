package com.saliouseck.wolofquran

import android.content.Context
import android.media.AudioAttributes
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Vibrations of the quiz answers (`QuizHaptics` in Dart).
 *
 * The predefined effects are used only when the phone declares them; otherwise
 * a plain vibration of a fixed duration, which every vibrator can play. Both
 * are declared as touch feedback, so the phone's own setting still applies.
 */
class QuizHaptics(private val context: Context) {
    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "light" -> vibrate(PREDEFINED_CLICK, LIGHT_MS)
                "strong" -> vibrate(PREDEFINED_HEAVY_CLICK, STRONG_MS)
                else -> {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
            }
            result.success(null)
        }
    }

    private fun vibrate(predefined: Int, durationMs: Long) {
        val vibrator = vibrator() ?: return
        if (!vibrator.hasVibrator()) return
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            @Suppress("DEPRECATION")
            vibrator.vibrate(durationMs, touchAudioAttributes())
            return
        }
        val effect = if (supports(vibrator, predefined)) {
            VibrationEffect.createPredefined(predefined)
        } else {
            VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            vibrator.vibrate(
                effect,
                VibrationAttributes.createForUsage(VibrationAttributes.USAGE_TOUCH),
            )
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(effect, touchAudioAttributes())
        }
    }

    private fun supports(vibrator: Vibrator, effect: Int): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
            vibrator.areAllEffectsSupported(effect) == Vibrator.VIBRATION_EFFECT_SUPPORT_YES

    private fun vibrator(): Vibrator? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            context.getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }

    private fun touchAudioAttributes(): AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()

    private companion object {
        const val CHANNEL = "com.saliouseck.wolofquran/haptics"
        const val LIGHT_MS = 40L
        const val STRONG_MS = 100L

        // VibrationEffect.EFFECT_CLICK and EFFECT_HEAVY_CLICK (API 29).
        const val PREDEFINED_CLICK = 0
        const val PREDEFINED_HEAVY_CLICK = 5
    }
}
