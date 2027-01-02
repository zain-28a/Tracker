package com.disciline.disciline.health

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel

/**
 * Opens the pages of Health Connect. `MainActivity` registers it.
 *
 * Android shows the permission screen only until it was refused twice; after that the user can only
 * allow reading on these pages, which the health plugin does not open.
 *
 * Channel `disciline/health`: `openSettings`.
 */
internal class HealthSettingsPlugin : FlutterPlugin {
    private var channel: MethodChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler { call, result ->
                if (call.method != "openSettings") {
                    result.notImplemented()
                } else if (open(context)) {
                    result.success(null)
                } else {
                    result.error("no_settings_page", null, null)
                }
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    /** The closest page that the device has and lets this app open. */
    private fun open(context: Context): Boolean = pages(context).any { page ->
        try {
            context.startActivity(page.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            true
        } catch (_: RuntimeException) {
            // Not there (ActivityNotFoundException), or not for other apps (SecurityException).
            false
        }
    }

    private fun pages(context: Context): List<Intent> = buildList {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            add(
                Intent("android.health.connect.action.MANAGE_HEALTH_PERMISSIONS")
                    .putExtra(Intent.EXTRA_PACKAGE_NAME, context.packageName),
            )
            add(Intent("android.health.connect.action.HEALTH_HOME_SETTINGS"))
        } else {
            add(Intent("androidx.health.ACTION_HEALTH_CONNECT_SETTINGS"))
        }
        add(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", context.packageName, null),
            ),
        )
    }

    private companion object {
        const val CHANNEL = "disciline/health"
    }
}
