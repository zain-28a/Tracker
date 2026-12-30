# Timer notification

One ongoing, silent notification for each running timer, on Android only. `TimerNotifier` follows the
stored timers and hands the whole list to the device; `TimerNotificationOpener` handles a tap and the
"Finish" button. The Android side is in `android/.../timers`, which also shows the list again after a
restart or an update.
