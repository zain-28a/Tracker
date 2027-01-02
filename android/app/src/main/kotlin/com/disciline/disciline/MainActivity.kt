package com.disciline.disciline

import com.disciline.disciline.accessibility.ScreenReaderPlugin
import com.disciline.disciline.feedback.FeedbackPlugin
import com.disciline.disciline.health.HealthSettingsPlugin
import com.disciline.disciline.screentime.ScreenTimePlugin
import io.flutter.embedding.android.FlutterFragmentActivity
import com.disciline.disciline.timers.TimerNotificationsPlugin
import io.flutter.embedding.engine.FlutterEngine

// A FlutterFragmentActivity, which the health plugin needs to show the permission screen.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(FeedbackPlugin())
        flutterEngine.plugins.add(ScreenReaderPlugin())
        flutterEngine.plugins.add(TimerNotificationsPlugin())
        flutterEngine.plugins.add(ScreenTimePlugin())
        flutterEngine.plugins.add(HealthSettingsPlugin())
    }
}
