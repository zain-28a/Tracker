package com.disciline.disciline.reminders

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver
import java.time.ZoneId
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/**
 * Keeps reminders at their time on the wall when the device changes its time zone: nine o'clock stays
 * nine o'clock.
 *
 * flutter_local_notifications keeps what it scheduled as JSON in its preferences, each with a local time
 * and the name of a zone. This puts in the time on the wall, which `ReminderScheduler` sends along, and the
 * new zone, and then has the plugin set its alarms again as it does after a restart. Should the plugin
 * ever keep its list in another way, nothing happens here and the app corrects the reminders the next
 * time it is opened.
 */
class TimeZoneReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_TIMEZONE_CHANGED) return
        val preferences = context.getSharedPreferences(LIST, Context.MODE_PRIVATE)
        val stored = preferences.getString(LIST, null) ?: return
        val moved =
            try {
                inZone(stored, ZoneId.systemDefault().id)
            } catch (error: JSONException) {
                // Without the error, which quotes what it could not read.
                Log.w("Reminders", "The list of reminders could not be read.")
                return
            }
        // Written before the plugin reads it again below.
        preferences.edit().putString(LIST, moved).commit()
        ScheduledNotificationBootReceiver().onReceive(context, Intent(Intent.ACTION_MY_PACKAGE_REPLACED))
    }

    companion object {
        /** The plugin's name for both the file and the list in it. */
        private const val LIST = "scheduled_notifications"

        /** The [stored] list with every reminder at its time on the wall in [zone]. */
        internal fun inZone(stored: String, zone: String): String {
            val list = JSONArray(stored)
            for (i in 0 until list.length()) {
                val reminder = list.getJSONObject(i)
                val payload = reminder.optString("payload")
                val wall = if (payload.startsWith("{")) JSONObject(payload).optString("wall") else ""
                if (wall.isEmpty()) continue
                reminder.put("scheduledDateTime", wall)
                reminder.put("timeZoneName", zone)
            }
            return list.toString()
        }
    }
}
