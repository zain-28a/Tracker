package com.disciline.disciline

import com.disciline.disciline.accessibility.ScreenReaderPlugin
import com.disciline.disciline.feedback.FeedbackPlugin
import com.disciline.disciline.timers.TimerNotificationsPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(FeedbackPlugin())
        flutterEngine.plugins.add(ScreenReaderPlugin())
        flutterEngine.plugins.add(TimerNotificationsPlugin())
    }
}
