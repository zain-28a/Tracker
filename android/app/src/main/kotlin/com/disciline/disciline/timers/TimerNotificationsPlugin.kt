package com.disciline.disciline.timers

import android.content.Context
import android.content.Intent
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import org.json.JSONObject

/**
 * The notifications of running timers, for the app. `MainActivity` registers it.
 *
 * Channel `disciline/timers`: `show` takes the whole list to be shown; `takeTap` returns what was last
 * chosen on a notification, once, or null. The Dart side is called with `tapped` when there is one.
 */
internal class TimerNotificationsPlugin :
    FlutterPlugin, ActivityAware, PluginRegistry.NewIntentListener {
    private var channel: MethodChannel? = null
    private var context: Context? = null
    private var activity: ActivityPluginBinding? = null
    private var tap: Map<String, Any>? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "show" -> {
                        val list = call.arguments as Map<*, *>
                        context?.let { context -> TimerNotifications.replace(context, JSONObject(list)) }
                        result.success(null)
                    }
                    "takeTap" -> {
                        result.success(tap)
                        tap = null
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding
        binding.addOnNewIntentListener(this)
        read(binding.activity.intent)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        onAttachedToActivity(binding)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        onDetachedFromActivity()
    }

    override fun onDetachedFromActivity() {
        activity?.removeOnNewIntentListener(this)
        activity = null
    }

    override fun onNewIntent(intent: Intent): Boolean {
        if (!read(intent)) return false
        channel?.invokeMethod("tapped", null)
        return true
    }

    /** Takes the tap out of [intent], if it carries one. */
    private fun read(intent: Intent?): Boolean {
        if (intent == null) return false
        val action = intent.action
        if (action != TimerNotifications.ACTION_OPEN && action != TimerNotifications.ACTION_FINISH) {
            return false
        }
        // Opened again from the recent apps with the same intent: that is not a new tap.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return false
        val timer = intent.getStringExtra(TimerNotifications.EXTRA_TIMER) ?: return false
        val record = intent.getStringExtra(TimerNotifications.EXTRA_RECORD) ?: return false
        tap = mapOf(
            "timer" to timer,
            "record" to record,
            "finish" to (action == TimerNotifications.ACTION_FINISH),
        )
        // Read once, also when the activity is attached anew.
        intent.action = Intent.ACTION_MAIN
        return true
    }

    private companion object {
        const val CHANNEL = "disciline/timers"
    }
}
