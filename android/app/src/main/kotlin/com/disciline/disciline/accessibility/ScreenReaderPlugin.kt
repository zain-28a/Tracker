package com.disciline.disciline.accessibility

import android.content.Context
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel

/**
 * Tells the app whether a screen reader is in use. `MainActivity` registers it.
 *
 * Channel `disciline/accessibility`: `touchExploration` returns a Boolean, and is called on the
 * Dart side with the new value when it changes.
 */
internal class ScreenReaderPlugin : FlutterPlugin {
    private var channel: MethodChannel? = null
    private var manager: AccessibilityManager? = null
    private val listener =
        AccessibilityManager.TouchExplorationStateChangeListener { enabled ->
            channel?.invokeMethod(METHOD, enabled)
        }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val manager = binding.applicationContext
            .getSystemService(Context.ACCESSIBILITY_SERVICE) as AccessibilityManager
        this.manager = manager
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler { call, result ->
                if (call.method == METHOD) {
                    result.success(manager.isTouchExplorationEnabled)
                } else {
                    result.notImplemented()
                }
            }
        }
        manager.addTouchExplorationStateChangeListener(listener)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        manager?.removeTouchExplorationStateChangeListener(listener)
        manager = null
        channel?.setMethodCallHandler(null)
        channel = null
    }

    private companion object {
        const val CHANNEL = "disciline/accessibility"
        const val METHOD = "touchExploration"
    }
}
