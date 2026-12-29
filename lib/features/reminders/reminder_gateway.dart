import 'package:flutter/foundation.dart';

/// One notification, ready to be handed to the device.
@immutable
class ReminderNotice {
  /// Creates a notification.
  const ReminderNotice({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.payload,
  });

  /// Its number on the device. Scheduling the same number again replaces it.
  final int id;

  /// When to show it.
  final DateTime at;

  /// The first line.
  final String title;

  /// The line below.
  final String body;

  /// What comes back when it is tapped, and what tells two versions of the
  /// same notification apart.
  final String payload;
}

/// The device's notifications, as far as reminders need them.
abstract interface class ReminderGateway {
  /// Whether this device can remind at all. Without it the choice of a reminder
  /// is not shown.
  bool get isSupported;

  /// How many reminders may wait at a time.
  int get capacity;

  /// The payload of a tapped reminder, until someone has dealt with it and set
  /// it back to `null`. The one that opened the app is included.
  ValueNotifier<String?> get tapped;

  /// Gets ready. Asks for nothing.
  Future<void> open();

  /// Names the kind of notification in the language of the app, for the
  /// device's settings.
  Future<void> describe({required String name, required String description});

  /// Whether notifications may be shown.
  Future<bool> isAllowed();

  /// Asks the user for permission, as far as the device lets the app ask.
  /// Returns whether it is given.
  Future<bool> askPermission();

  /// The payloads of the reminders that wait, by id.
  Future<Map<int, String>> waiting();

  /// Schedules [notice], in the place of one with the same id.
  Future<void> schedule(ReminderNotice notice);

  /// Takes back the reminder with [id].
  Future<void> cancel(int id);
}

/// No reminders: the web, the desktop and most tests.
class NoReminders implements ReminderGateway {
  /// Creates it.
  const NoReminders();

  static final ValueNotifier<String?> _never = ValueNotifier<String?>(null);

  @override
  bool get isSupported => false;

  @override
  int get capacity => 0;

  @override
  ValueNotifier<String?> get tapped => _never;

  @override
  Future<void> open() async {}

  @override
  Future<void> describe({required String name, required String description}) async {}

  @override
  Future<bool> isAllowed() async => false;

  @override
  Future<bool> askPermission() async => false;

  @override
  Future<Map<int, String>> waiting() async => const <int, String>{};

  @override
  Future<void> schedule(ReminderNotice notice) async {}

  @override
  Future<void> cancel(int id) async {}
}
