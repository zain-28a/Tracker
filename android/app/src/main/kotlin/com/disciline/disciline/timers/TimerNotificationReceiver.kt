package com.disciline.disciline.timers

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Puts the notifications of running timers back after a restart or an update of the app, and notes the
 * ones the user swipes away.
 */
class TimerNotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            TimerNotifications.ACTION_DISMISSED ->
                intent.getStringExtra(TimerNotifications.EXTRA_RUN)?.let {
                    TimerNotifications.dismiss(context, it)
                }
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "android.intent.action.QUICKBOOT_POWERON" -> TimerNotifications.restore(context)
        }
    }
}
