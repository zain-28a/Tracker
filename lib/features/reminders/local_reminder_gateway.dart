import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'reminder_gateway.dart';

/// Reminders through `flutter_local_notifications`, on Android and iOS.
///
/// A reminder is given to the plugin as an instant. When the device changes its
/// time zone, `TimeZoneReceiver` on Android moves it to the same time on the
/// wall; elsewhere that happens the next time the app is opened.
class LocalReminderGateway implements ReminderGateway {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  static const String _channel = 'reminders';

  String _name = 'Reminders';
  String _description = '';

  @override
  final ValueNotifier<String?> tapped = ValueNotifier<String?>(null);

  @override
  bool get isSupported => true;

  // iOS keeps the nearest 64 and drops the rest. Android has room for 500, but
  // the plugin writes its whole list anew for each.
  @override
  int get capacity => defaultTargetPlatform == TargetPlatform.iOS ? 60 : 120;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

  @override
  Future<void> open() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) => tapped.value = response.payload,
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      tapped.value = launch!.notificationResponse?.payload;
    }
  }

  @override
  Future<void> describe({required String name, required String description}) async {
    _name = name;
    _description = description;
    await _android?.createNotificationChannel(
      AndroidNotificationChannel(
        _channel,
        name,
        description: description,
        importance: Importance.high,
      ),
    );
  }

  @override
  Future<bool> isAllowed() async =>
      await _android?.areNotificationsEnabled() ??
      (await _ios?.checkPermissions())?.isEnabled ??
      false;

  @override
  Future<bool> askPermission() async =>
      await _android?.requestNotificationsPermission() ??
      await _ios?.requestPermissions(alert: true, sound: true) ??
      false;

  @override
  Future<Map<int, String>> waiting() async => <int, String>{
    for (final request in await _plugin.pendingNotificationRequests())
      request.id: request.payload ?? '',
  };

  @override
  Future<void> schedule(ReminderNotice notice) async => _plugin.zonedSchedule(
    id: notice.id,
    title: notice.title,
    body: notice.body,
    payload: notice.payload,
    scheduledDate: tz.TZDateTime.from(notice.at, tz.UTC),
    // To the minute where the device lets the app do so without asking the
    // user; else as near as it wishes.
    androidScheduleMode: await _android?.canScheduleExactNotifications() ?? false
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        _channel,
        _name,
        channelDescription: _description,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        // Without its text on a locked screen, for who chose that on the device.
        visibility: NotificationVisibility.private,
        styleInformation: const BigTextStyleInformation(''),
      ),
      iOS: const DarwinNotificationDetails(),
    ),
  );

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);
}
