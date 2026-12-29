package com.disciline.disciline.feedback

import android.app.Activity
import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The Android side of the app's feedback service. `MainActivity` registers it.
 *
 * Channel `disciline/feedback`:
 * - `capability` returns `{tier: String, systemEnabled: Boolean}`.
 * - `play` takes `{token: String, intensity: Double, strength: Double}` and returns null. A token
 *   this build does not know is ignored.
 */
internal class FeedbackPlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var player: HapticPlayer? = null
    private var activity: Activity? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        player = HapticPlayer(binding.applicationContext)
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        player?.cancelPending()
        player = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val player = player
        when {
            player == null -> result.success(null)
            call.method == "play" -> {
                play(player, call)
                result.success(null)
            }
            call.method == "capability" -> result.success(
                mapOf("tier" to player.tier.key, "systemEnabled" to player.isEnabledBySystem)
            )
            else -> result.notImplemented()
        }
    }

    private fun play(player: HapticPlayer, call: MethodCall) {
        val token = HapticToken.of(call.argument<String>("token")) ?: return
        try {
            player.play(
                token,
                intensity = call.unit("intensity"),
                strength = call.unit("strength"),
                view = activity?.window?.decorView,
            )
        } catch (e: RuntimeException) {
            // Some vendor builds throw from the vibrator service. Feedback is never worth a crash.
            Log.w(TAG, "Could not play ${token.key}", e)
        }
    }

    /** The number argument [name] kept within 0 to 1; 1 when it is missing. */
    private fun MethodCall.unit(name: String): Float =
        (argument<Number>(name)?.toFloat() ?: 1f).coerceIn(0f, 1f)

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() = detachActivity()

    override fun onDetachedFromActivity() = detachActivity()

    private fun detachActivity() {
        player?.cancelPending()
        activity = null
    }

    private companion object {
        const val CHANNEL = "disciline/feedback"
        const val TAG = "DiscilineFeedback"
    }
}
