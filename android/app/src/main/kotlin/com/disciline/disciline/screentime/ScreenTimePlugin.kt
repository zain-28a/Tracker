package com.disciline.disciline.screentime

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * The usage history, for screen time. `MainActivity` registers it.
 *
 * Channel `disciline/screen_time`: `hasAccess`, `openAccessSettings`, `openAppInfo`, `events` (rows of
 * time, event number, package, activity), `excludedPackages` and `labels`. What it returns names apps:
 * nothing here logs or keeps it.
 */
internal class ScreenTimePlugin : FlutterPlugin {
    private var channel: MethodChannel? = null
    private var context: Context? = null
    private var worker: ExecutorService? = null
    private val main = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        worker = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler { call, result -> handle(call, result) }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
        worker?.shutdown()
        worker = null
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        val context = context ?: return result.error("detached", null, null)
        when (call.method) {
            "hasAccess" -> answer(result) { hasAccess(context) }
            "openAccessSettings" -> answer(result) { openAccessSettings(context) }
            "openAppInfo" -> answer(result) { openAppInfo(context) }
            "events" -> {
                val from = call.argument<Number>("from")!!.toLong()
                val to = call.argument<Number>("to")!!.toLong()
                inBackground(result) { events(context, from, to) }
            }
            "excludedPackages" -> answer(result) { excluded(context) }
            "labels" -> {
                val packages = (call.arguments as List<*>).filterIsInstance<String>()
                inBackground(result) { labels(context, packages) }
            }
            else -> result.notImplemented()
        }
    }

    private fun answer(result: MethodChannel.Result, work: () -> Any?) {
        try {
            result.success(work())
        } catch (error: RuntimeException) {
            // Only the kind of error: its message could name an app.
            result.error("failed", error.javaClass.simpleName, null)
        }
    }

    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) {
        worker?.execute {
            try {
                val value = work()
                main.post { result.success(value) }
            } catch (error: RuntimeException) {
                main.post { result.error("failed", error.javaClass.simpleName, null) }
            }
        }
    }

    private fun hasAccess(context: Context): Boolean {
        val ops = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = ops.unsafeCheckOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            Process.myUid(),
            context.packageName,
        )
        if (mode != AppOpsManager.MODE_DEFAULT) return mode == AppOpsManager.MODE_ALLOWED
        return context.checkSelfPermission(android.Manifest.permission.PACKAGE_USAGE_STATS) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun openAccessSettings(context: Context): Any? {
        val list = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            // Many devices go straight to this app's switch when it is named.
            context.startActivity(Intent(list).setData(own(context)))
        } catch (_: RuntimeException) {
            // Not there, or not for other apps: the list of all apps always is.
            context.startActivity(list)
        }
        return null
    }

    private fun openAppInfo(context: Context): Any? {
        context.startActivity(
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, own(context))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        return null
    }

    private fun own(context: Context): Uri = Uri.fromParts("package", context.packageName, null)

    private fun events(context: Context, from: Long, to: Long): List<List<Any?>> {
        val manager = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        // Null while the user has not unlocked the device.
        val events: UsageEvents = manager.queryEvents(from, to)
            ?: throw IllegalStateException()
        val event = UsageEvents.Event()
        val rows = ArrayList<List<Any?>>()
        while (events.getNextEvent(event)) {
            if (event.eventType in WANTED) {
                rows.add(listOf(event.timeStamp, event.eventType, event.packageName, event.className))
            }
        }
        return rows
    }

    /** The launchers and the system UI. */
    private fun excluded(context: Context): List<String> {
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val launchers = context.packageManager.queryIntentActivities(home, 0)
            // Below zero is a stand-in, such as the one inside the Settings app.
            .filter { it.priority >= 0 }
            .map { it.activityInfo.packageName }
        return launchers + SYSTEM_UI
    }

    /** The names of those of [packages] that the manifest's queries make visible. */
    private fun labels(context: Context, packages: List<String>): Map<String, String> {
        val manager = context.packageManager
        val names = HashMap<String, String>()
        for (name in packages) {
            try {
                names[name] = manager.getApplicationLabel(manager.getApplicationInfo(name, 0)).toString()
            } catch (_: PackageManager.NameNotFoundException) {
                // Not an app with an icon of its own: counted without a name.
            }
        }
        return names
    }

    private companion object {
        const val CHANNEL = "disciline/screen_time"
        const val SYSTEM_UI = "com.android.systemui"

        val WANTED = setOf(
            UsageEvents.Event.ACTIVITY_RESUMED,
            UsageEvents.Event.ACTIVITY_PAUSED,
            UsageEvents.Event.ACTIVITY_STOPPED,
            UsageEvents.Event.SCREEN_NON_INTERACTIVE,
            UsageEvents.Event.KEYGUARD_SHOWN,
            UsageEvents.Event.DEVICE_SHUTDOWN,
            UsageEvents.Event.DEVICE_STARTUP,
        )
    }
}
