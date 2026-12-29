package com.disciline.disciline.feedback

import android.content.Context
import android.media.AudioAttributes
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import android.view.View

/**
 * What the device's vibration motor can do.
 *
 * @property key the name sent over the channel.
 */
internal enum class HapticTier(val key: String) {
    /** Tier A: every primitive of the vocabulary, with amplitude control. */
    RICH("rich"),

    /** Tier B: the system's feedback constants and predefined effects. */
    CLEAR("clear"),

    /** Tier C: no amplitude control; only a few outcomes play. */
    REDUCED("reduced"),

    /** No vibration motor. */
    NONE("none"),
}

/**
 * Plays [HapticToken]s in the best way the device supports, honouring the system's touch feedback
 * setting. Call it from the main thread.
 */
internal class HapticPlayer(private val context: Context) {
    private val vibrator: Vibrator? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            context.getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }

    private val handler = Handler(Looper.getMainLooper())

    /** The device's tier. Detected once, on first use. */
    val tier: HapticTier by lazy(LazyThreadSafetyMode.NONE) { detectTier() }

    /** Whether the user allows touch feedback in the system settings. */
    val isEnabledBySystem: Boolean
        // Deprecated in API 33 in favour of USAGE_TOUCH, which [vibrate] also sets. It is still
        // read here because it is the only public way to know the answer, and because older
        // versions do not check it for a direct vibration.
        @Suppress("DEPRECATION")
        get() = Settings.System.getInt(
            context.contentResolver,
            Settings.System.HAPTIC_FEEDBACK_ENABLED,
            1,
        ) != 0

    /**
     * Plays [token].
     *
     * @param intensity 0 to 1, for tokens that vary continuously.
     * @param strength 0 to 1, scales the rich route. Constants have a fixed strength.
     * @param view the view the clear route plays through; without one, constants stay silent.
     */
    fun play(token: HapticToken, intensity: Float, strength: Float, view: View?) {
        if (tier == HapticTier.NONE || !isEnabledBySystem) return
        if (tier == HapticTier.REDUCED && !token.playsWhenReduced) return
        // The second pulse of an older cue must not land on top of this one.
        cancelPending()
        if (tier == HapticTier.RICH) {
            playRich(HapticVocabulary.rich(token, intensity), strength)
        } else {
            HapticVocabulary.clear(token, Build.VERSION.SDK_INT)?.let { playClear(it, view) }
        }
    }

    /** Drops a second pulse that has not played yet. */
    fun cancelPending() = handler.removeCallbacksAndMessages(null)

    private fun detectTier(): HapticTier {
        val vibrator = vibrator
        return when {
            vibrator == null || !vibrator.hasVibrator() -> HapticTier.NONE
            !vibrator.hasAmplitudeControl() -> HapticTier.REDUCED
            // Compositions exist since API 30, but LOW_TICK, THUD and SPIN are API 31 and the
            // support query is only reliable from there.
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                vibrator.areAllPrimitivesSupported(*HapticVocabulary.primitives) -> HapticTier.RICH
            else -> HapticTier.CLEAR
        }
    }

    private fun playRich(steps: List<RichStep>, strength: Float) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        val composition = VibrationEffect.startComposition()
        for (step in steps) {
            val scale = (step.scale * strength).coerceIn(0f, 1f)
            composition.addPrimitive(step.primitive, scale, step.pauseMs)
        }
        vibrate(composition.compose())
    }

    private fun playClear(cue: ClearCue, view: View?) {
        playOnce(cue.effect, view)
        cue.repeatAfterMs?.let { delay -> handler.postDelayed({ playOnce(cue.effect, view) }, delay) }
    }

    private fun playOnce(effect: ClearEffect, view: View?) {
        when (effect) {
            is ClearEffect.Constant -> view?.performHapticFeedback(effect.id)
            is ClearEffect.Predefined -> vibrate(VibrationEffect.createPredefined(effect.id))
        }
    }

    /** Vibrates as touch feedback, so the system applies the user's touch strength to it. */
    private fun vibrate(effect: VibrationEffect) {
        val vibrator = vibrator ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            vibrator.vibrate(effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_TOUCH))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(effect, touchAudioAttributes)
        }
    }

    private companion object {
        /** Read by the system as touch feedback before API 33. */
        val touchAudioAttributes: AudioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
    }
}
