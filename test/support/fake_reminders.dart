import 'package:disciline/features/reminders/reminder_gateway.dart';
import 'package:flutter/foundation.dart';

/// A device that remembers what was scheduled on it.
class FakeReminders implements ReminderGateway {
  /// Creates the device. The user answers a request for permission with [grants].
  FakeReminders({this.capacity = 100, this.allowed = false, this.grants = true});

  /// What waits, by id.
  final Map<int, ReminderNotice> notices = <int, ReminderNotice>{};

  /// How often something was handed over.
  int scheduled = 0;

  /// How often the user was asked.
  int asked = 0;

  /// Whether notifications may be shown.
  bool allowed;

  /// The answer to a request.
  final bool grants;

  /// The name of the channel.
  String? name;

  /// What waits, nearest first, as "10 17:00 Title: body".
  List<String> get list => <String>[
    for (final notice in notices.values.toList()..sort((a, b) => a.at.compareTo(b.at)))
      '${notice.at.day} ${notice.at.hour}:${'${notice.at.minute}'.padLeft(2, '0')} '
          '${notice.title}: ${notice.body}',
  ];

  @override
  final int capacity;

  @override
  bool get isSupported => true;

  @override
  final ValueNotifier<String?> tapped = ValueNotifier<String?>(null);

  @override
  Future<void> open() async {}

  @override
  Future<void> describe({required String name, required String description}) async =>
      this.name = name;

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<bool> askPermission() async {
    asked++;
    return allowed = grants;
  }

  @override
  Future<Map<int, String>> waiting() async => <int, String>{
    for (final notice in notices.values) notice.id: notice.payload,
  };

  @override
  Future<void> schedule(ReminderNotice notice) async {
    scheduled++;
    notices[notice.id] = notice;
  }

  @override
  Future<void> cancel(int id) async => notices.remove(id);
}
