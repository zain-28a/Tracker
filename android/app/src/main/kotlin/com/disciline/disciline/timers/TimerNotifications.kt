package com.disciline.disciline.timers

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.drawable.Icon
import android.os.Bundle
import android.util.Log
import com.disciline.disciline.R
import org.json.JSONException
import org.json.JSONObject

/**
 * The notifications of the running timers: one each, silent and ongoing, with a clock that the system
 * draws from the instant it is given, so nothing has to run while a timer does.
 *
 * On Android 16 and newer each asks to be a Live Update, which is what One UI can show in its Now Bar.
 * The last list is kept in the preferences, to be shown again after a restart or an update of the app.
 */
internal object TimerNotifications {
    const val ACTION_OPEN = "com.disciline.disciline.timers.OPEN"
    const val ACTION_FINISH = "com.disciline.disciline.timers.FINISH"
    const val ACTION_DISMISSED = "com.disciline.disciline.timers.DISMISSED"
    const val EXTRA_TIMER = "timer"
    const val EXTRA_RECORD = "record"
    const val EXTRA_RUN = "run"

    private const val PREFERENCES = "timer_notifications"
    private const val KEY_LIST = "list"
    private const val KEY_DISMISSED = "dismissed"
    private const val CHANNEL = "timers"
    private const val TAG = "timer:"
    private const val ID = 1

    /** What `NotificationCompat.Builder.setRequestPromotedOngoing` puts into the extras. */
    private const val EXTRA_PROMOTE = "android.requestPromotedOngoing"

    /** Keeps [list], in the form `AndroidTimerNotifications` sends, and shows it. */
    fun replace(context: Context, list: JSONObject) {
        preferences(context).edit().putString(KEY_LIST, list.toString()).apply()
        show(context, list)
    }

    /** Shows the last list again. */
    fun restore(context: Context) {
        val stored = preferences(context).getString(KEY_LIST, null) ?: return
        try {
            show(context, JSONObject(stored))
        } catch (error: JSONException) {
            // Without the error, which quotes what it could not read.
            Log.w("Timers", "The list of timers could not be read.")
        }
    }

    /** Remembers that the user swiped away the notification of [run], so that it stays away. */
    fun dismiss(context: Context, run: String) {
        val preferences = preferences(context)
        val dismissed = preferences.getStringSet(KEY_DISMISSED, null).orEmpty() + run
        preferences.edit().putStringSet(KEY_DISMISSED, dismissed).apply()
    }

    private fun preferences(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)

    private fun show(context: Context, list: JSONObject) {
        val manager = context.getSystemService(NotificationManager::class.java)
        // Low: seen but never heard. A Live Update may not use the minimum.
        val channel =
            NotificationChannel(CHANNEL, list.getString("channelName"), NotificationManager.IMPORTANCE_LOW)
        channel.description = list.getString("channelDescription")
        channel.setShowBadge(false)
        manager.createNotificationChannel(channel)

        val array = list.getJSONArray("timers")
        val timers = (0 until array.length()).map { array.getJSONObject(it) }

        val wanted = timers.map { TAG + it.getString("timer") }.toSet()
        for (shown in manager.activeNotifications) {
            val tag = shown.tag ?: continue
            if (tag.startsWith(TAG) && tag !in wanted) manager.cancel(tag, shown.id)
        }

        val preferences = preferences(context)
        val dismissed = preferences.getStringSet(KEY_DISMISSED, null).orEmpty()
        val runs = timers.map { runOf(it) }.toSet()
        if (!runs.containsAll(dismissed)) {
            preferences.edit().putStringSet(KEY_DISMISSED, dismissed.intersect(runs)).apply()
        }
        for (timer in timers) {
            if (runOf(timer) in dismissed) continue
            manager.notify(TAG + timer.getString("timer"), ID, build(context, list, timer))
        }
    }

    /** One stretch of running: a timer that is paused and resumed begins another. */
    private fun runOf(timer: JSONObject): String =
        "${timer.getString("record")}@${timer.getLong("since")}"

    private fun build(context: Context, list: JSONObject, timer: JSONObject): Notification {
        val subject = timer.getString("timer")
        val promote = Bundle()
        promote.putBoolean(EXTRA_PROMOTE, true)
        val finish =
            Notification.Action.Builder(
                    Icon.createWithResource(context, R.drawable.ic_notification),
                    list.getString("finishLabel"),
                    launch(context, ACTION_FINISH, timer),
                )
                .build()
        val dismissed =
            Intent(context, TimerNotificationReceiver::class.java)
                .setAction(ACTION_DISMISSED)
                .putExtra(EXTRA_RUN, runOf(timer))
        // What a locked screen shows to those who hide what is private there: no name.
        val locked =
            Notification.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(list.getString("text"))
                .setCategory(Notification.CATEGORY_STOPWATCH)
                .setWhen(timer.getLong("since"))
                .setShowWhen(true)
                .setUsesChronometer(true)
                .build()
        return Notification.Builder(context, CHANNEL)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(locked)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(timer.getString("title"))
            .setContentText(list.getString("text"))
            .setColor(timer.getLong("color").toInt())
            .setCategory(Notification.CATEGORY_STOPWATCH)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setWhen(timer.getLong("since"))
            .setShowWhen(true)
            .setUsesChronometer(true)
            // A group of its own, so that several are not folded into one.
            .setGroup(TAG + subject)
            .setContentIntent(launch(context, ACTION_OPEN, timer))
            .setDeleteIntent(
                PendingIntent.getBroadcast(
                    context,
                    subject.hashCode(),
                    dismissed,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
            )
            .addAction(finish)
            .addExtras(promote)
            .build()
    }

    /**
     * Opens the app with what was chosen. The app itself finishes a timer, as it alone may write the data.
     * The intent carries no data URI: Flutter would take one for a route.
     */
    private fun launch(context: Context, action: String, timer: JSONObject): PendingIntent {
        val subject = timer.getString("timer")
        val intent = checkNotNull(context.packageManager.getLaunchIntentForPackage(context.packageName))
        intent
            .setAction(action)
            .putExtra(EXTRA_TIMER, subject)
            .putExtra(EXTRA_RECORD, timer.getString("record"))
        return PendingIntent.getActivity(
            context,
            subject.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
