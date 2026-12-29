package com.disciline.disciline.feedback

import android.os.Build
import android.os.VibrationEffect
import android.os.VibrationEffect.Composition
import android.view.HapticFeedbackConstants

/**
 * The feedback events, matching the Dart enum `FeedbackToken` name for name.
 *
 * @property key the name sent over the channel.
 * @property playsWhenReduced whether the token still plays on [HapticTier.REDUCED] hardware,
 *   where every pulse is a full-strength buzz.
 */
internal enum class HapticToken(val key: String, val playsWhenReduced: Boolean = false) {
    TICK("tick"),
    SCRUB_TICK("scrubTick"),
    SELECTION("selection"),
    TOGGLE_ON("toggleOn"),
    TOGGLE_OFF("toggleOff"),
    PRESS("press"),
    LONG_PRESS("longPress", playsWhenReduced = true),
    DRAG_START("dragStart"),
    DRAG_SNAP("dragSnap"),
    DRAG_DROP("dragDrop"),
    RESIST("resist"),
    THRESHOLD_ARM("thresholdArm", playsWhenReduced = true),
    THRESHOLD_DISARM("thresholdDisarm"),
    TIMER_START("timerStart"),
    TIMER_STOP("timerStop"),
    SUCCESS("success", playsWhenReduced = true),
    WARNING("warning"),
    ERROR("error", playsWhenReduced = true),
    MILESTONE("milestone"),
    CELEBRATE("celebrate");

    companion object {
        private val byKey = entries.associateBy(HapticToken::key)

        /** The token named [key], or null when this build does not know it. */
        fun of(key: String?): HapticToken? = byKey[key]
    }
}

/** One primitive of a composition: its strength (0 to 1) and the silence before it. */
internal data class RichStep(val primitive: Int, val scale: Float, val pauseMs: Int = 0)

/** One effect of the clear route. */
internal sealed interface ClearEffect {
    /** A [HapticFeedbackConstants] value, played through the view. */
    data class Constant(val id: Int) : ClearEffect

    /** A predefined [VibrationEffect], for events whose constant is newer than the device. */
    data class Predefined(val id: Int) : ClearEffect
}

/** What the clear route plays: [effect], and once more after [repeatAfterMs] when it is set. */
internal data class ClearCue(val effect: ClearEffect, val repeatAfterMs: Long? = null)

/** Table 2 of the interaction report: how each token feels on each kind of device. */
internal object HapticVocabulary {
    /** Every primitive [rich] uses. The rich route needs all of them. */
    val primitives: IntArray = intArrayOf(
        Composition.PRIMITIVE_CLICK,
        Composition.PRIMITIVE_TICK,
        Composition.PRIMITIVE_LOW_TICK,
        Composition.PRIMITIVE_THUD,
        Composition.PRIMITIVE_SPIN,
        Composition.PRIMITIVE_QUICK_RISE,
        Composition.PRIMITIVE_SLOW_RISE,
        Composition.PRIMITIVE_QUICK_FALL,
    )

    /** The composition for [token]. Only [HapticToken.RESIST] follows [intensity], 0 to 1. */
    fun rich(token: HapticToken, intensity: Float): List<RichStep> = when (token) {
        HapticToken.TICK -> listOf(RichStep(Composition.PRIMITIVE_TICK, 0.5f))
        HapticToken.SCRUB_TICK -> listOf(RichStep(Composition.PRIMITIVE_LOW_TICK, 0.5f))
        HapticToken.SELECTION -> listOf(RichStep(Composition.PRIMITIVE_TICK, 0.7f))
        HapticToken.TOGGLE_ON -> listOf(RichStep(Composition.PRIMITIVE_CLICK, 0.7f))
        HapticToken.TOGGLE_OFF -> listOf(RichStep(Composition.PRIMITIVE_TICK, 0.7f))
        HapticToken.PRESS -> listOf(RichStep(Composition.PRIMITIVE_CLICK, 0.5f))
        HapticToken.LONG_PRESS -> listOf(RichStep(Composition.PRIMITIVE_CLICK, 1f))
        HapticToken.DRAG_START -> listOf(RichStep(Composition.PRIMITIVE_CLICK, 0.7f))
        HapticToken.DRAG_SNAP -> listOf(RichStep(Composition.PRIMITIVE_TICK, 1f))
        HapticToken.DRAG_DROP -> listOf(RichStep(Composition.PRIMITIVE_THUD, 0.5f))
        HapticToken.RESIST ->
            listOf(RichStep(Composition.PRIMITIVE_LOW_TICK, 0.2f + 0.8f * intensity))
        HapticToken.THRESHOLD_ARM -> listOf(RichStep(Composition.PRIMITIVE_CLICK, 1f))
        HapticToken.THRESHOLD_DISARM -> listOf(RichStep(Composition.PRIMITIVE_TICK, 0.5f))
        HapticToken.TIMER_START -> listOf(
            RichStep(Composition.PRIMITIVE_QUICK_RISE, 0.7f),
            RichStep(Composition.PRIMITIVE_CLICK, 1f, pauseMs = 50),
        )
        HapticToken.TIMER_STOP -> listOf(
            RichStep(Composition.PRIMITIVE_CLICK, 1f),
            RichStep(Composition.PRIMITIVE_QUICK_FALL, 0.5f),
        )
        HapticToken.SUCCESS -> listOf(
            RichStep(Composition.PRIMITIVE_CLICK, 0.7f),
            RichStep(Composition.PRIMITIVE_CLICK, 1f, pauseMs = 55),
        )
        HapticToken.WARNING -> listOf(
            RichStep(Composition.PRIMITIVE_CLICK, 0.9f),
            RichStep(Composition.PRIMITIVE_CLICK, 0.7f, pauseMs = 91),
        )
        HapticToken.ERROR -> listOf(
            RichStep(Composition.PRIMITIVE_CLICK, 0.8f),
            RichStep(Composition.PRIMITIVE_CLICK, 0.8f, pauseMs = 45),
            RichStep(Composition.PRIMITIVE_CLICK, 1f, pauseMs = 43),
            RichStep(Composition.PRIMITIVE_CLICK, 0.6f, pauseMs = 41),
        )
        HapticToken.MILESTONE -> listOf(
            RichStep(Composition.PRIMITIVE_SLOW_RISE, 0.5f),
            RichStep(Composition.PRIMITIVE_QUICK_FALL, 0.5f),
            RichStep(Composition.PRIMITIVE_TICK, 1f, pauseMs = 100),
        )
        HapticToken.CELEBRATE -> listOf(
            RichStep(Composition.PRIMITIVE_SPIN, 0.8f),
            RichStep(Composition.PRIMITIVE_SPIN, 0.6f, pauseMs = 30),
            RichStep(Composition.PRIMITIVE_THUD, 1f),
        )
    }

    /**
     * The clear cue for [token] on a device running API level [sdk], or null when the token stays
     * silent there. The app's lowest API level is 29, so older constants need no check.
     */
    fun clear(token: HapticToken, sdk: Int): ClearCue? {
        val api30 = sdk >= Build.VERSION_CODES.R
        val api34 = sdk >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE

        fun constant(id: Int) = ClearCue(ClearEffect.Constant(id))
        fun predefined(id: Int) = ClearCue(ClearEffect.Predefined(id))
        fun confirm() =
            if (api30) constant(HapticFeedbackConstants.CONFIRM)
            else predefined(VibrationEffect.EFFECT_HEAVY_CLICK)
        fun gestureEnd() =
            if (api30) constant(HapticFeedbackConstants.GESTURE_END)
            else predefined(VibrationEffect.EFFECT_CLICK)

        return when (token) {
            HapticToken.TICK, HapticToken.DRAG_SNAP -> constant(
                if (api34) HapticFeedbackConstants.SEGMENT_TICK
                else HapticFeedbackConstants.CLOCK_TICK
            )
            HapticToken.SCRUB_TICK ->
                if (api34) constant(HapticFeedbackConstants.SEGMENT_FREQUENT_TICK) else null
            HapticToken.SELECTION -> constant(HapticFeedbackConstants.VIRTUAL_KEY)
            HapticToken.TOGGLE_ON -> constant(
                if (api34) HapticFeedbackConstants.TOGGLE_ON
                else HapticFeedbackConstants.VIRTUAL_KEY
            )
            HapticToken.TOGGLE_OFF -> constant(
                if (api34) HapticFeedbackConstants.TOGGLE_OFF
                else HapticFeedbackConstants.VIRTUAL_KEY
            )
            HapticToken.PRESS -> constant(HapticFeedbackConstants.KEYBOARD_PRESS)
            HapticToken.LONG_PRESS -> constant(HapticFeedbackConstants.LONG_PRESS)
            HapticToken.DRAG_START -> constant(
                if (api34) HapticFeedbackConstants.DRAG_START
                else HapticFeedbackConstants.LONG_PRESS
            )
            HapticToken.DRAG_DROP, HapticToken.TIMER_STOP -> gestureEnd()
            // A constant has one strength, so it cannot express a rising pull.
            HapticToken.RESIST -> null
            HapticToken.THRESHOLD_ARM -> constant(
                if (api34) HapticFeedbackConstants.GESTURE_THRESHOLD_ACTIVATE
                else HapticFeedbackConstants.CONTEXT_CLICK
            )
            HapticToken.THRESHOLD_DISARM -> constant(
                if (api34) HapticFeedbackConstants.GESTURE_THRESHOLD_DEACTIVATE
                else HapticFeedbackConstants.CONTEXT_CLICK
            )
            HapticToken.TIMER_START, HapticToken.SUCCESS -> confirm()
            HapticToken.WARNING -> constant(HapticFeedbackConstants.KEYBOARD_TAP)
            HapticToken.ERROR ->
                if (api30) constant(HapticFeedbackConstants.REJECT)
                else predefined(VibrationEffect.EFFECT_DOUBLE_CLICK)
            HapticToken.MILESTONE, HapticToken.CELEBRATE -> confirm().copy(repeatAfterMs = 150)
        }
    }
}
