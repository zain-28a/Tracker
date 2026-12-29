import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../app/app_scope.dart';
import '../../core/settings/app_settings.dart';
import '../../domain/agenda/agenda.dart';
import '../../domain/agenda/wall_date_time.dart';
import '../../domain/reminders/reminder.dart';
import '../../domain/tasks/tasks.dart';
import '../../l10n/app_localizations.dart';
import '../entry/entry_text.dart';
import 'reminder_gateway.dart';
import 'reminder_text.dart';

/// Keeps the notifications that wait on the device in step with the tasks and
/// appointments.
///
/// It works out what should wait and hands over the difference: after every
/// change (an edit, a delete, a finished task, an import, another language) and
/// each time the app is opened. The device holds a limited number, so only the
/// nearest reminders wait; those of something that repeats move up as time
/// goes by.
class ReminderScheduler {
  /// Creates the scheduler over the data and the gateway of [services].
  ReminderScheduler(this._services);

  final AppServices _services;

  /// How far ahead reminders are looked for.
  static const Duration horizon = Duration(days: 366);

  /// How many are handed over again at the start of the app even if they seem
  /// to wait: a device that stopped the app by force has forgotten them.
  static const int renewed = 24;

  final List<StreamSubscription<void>> _subscriptions = <StreamSubscription<void>>[];
  AppLifecycleListener? _lifecycle;

  List<Task>? _tasks;
  Agenda? _agenda;
  String? _described;
  bool _isFirst = true;
  bool _isStale = false;
  Future<void>? _running;

  ReminderGateway get _gateway => _services.reminders;

  /// Begins to follow the data. Does nothing where there are no reminders.
  Future<void> start() async {
    if (!_gateway.isSupported) return;
    try {
      await _gateway.open();
    } on Object catch (error, stack) {
      return _report(error, stack);
    }
    _subscriptions
      ..add(
        _services.repositories.tasks.tasks.watchOpen().listen((tasks) {
          _tasks = tasks;
          unawaited(refresh());
        }),
      )
      ..add(
        _services.appointments.watchAgenda().listen((agenda) {
          _agenda = agenda;
          unawaited(refresh());
        }),
      );
    _services.settings.addListener(refresh);
    _lifecycle = AppLifecycleListener(onResume: refresh);
  }

  /// Stops following. What waits on the device stays.
  Future<void> stop() async {
    _services.settings.removeListener(refresh);
    _lifecycle?.dispose();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
  }

  /// Brings the device up to date. A call while one is at work is made good
  /// when that one ends.
  Future<void> refresh() {
    _isStale = true;
    return _running ??= _work().whenComplete(() => _running = null);
  }

  Future<void> _work() async {
    while (_isStale) {
      _isStale = false;
      try {
        await _sync();
      } on Object catch (error, stack) {
        _report(error, stack);
      }
    }
  }

  /// Losing a reminder must never take the app down with it.
  static void _report(Object error, StackTrace stack) => FlutterError.reportError(
    FlutterErrorDetails(exception: error, stack: stack, library: 'disciline reminders'),
  );

  Future<void> _sync() async {
    final tasks = _tasks, agenda = _agenda;
    if (tasks == null || agenda == null) return;
    final text = await _text();
    final wanted = _wanted(tasks, agenda, text);
    final waiting = await _gateway.waiting();
    for (final id in waiting.keys) {
      if (!wanted.containsKey(id)) await _gateway.cancel(id);
    }
    var renew = _isFirst ? renewed : 0;
    _isFirst = false;
    for (final notice in wanted.values) {
      if (waiting[notice.id] == notice.payload && renew-- <= 0) continue;
      // Its time may have come while the others were handed over.
      if (notice.at.isAfter(_services.clock.now())) await _gateway.schedule(notice);
    }
  }

  /// What should wait, nearest first.
  Map<int, ReminderNotice> _wanted(List<Task> tasks, Agenda agenda, ReminderText text) {
    final now = _services.clock.now();
    final until = now.add(horizon);
    final rule = _services.logicalDay;
    final reminders =
        <Reminder>[
          for (final task in tasks) ...task.remindersAfter(now, rule),
          for (final due in agenda.remindersBetween(now, until))
            if (due.at.isAfter(now)) Reminder.ofAppointment(due),
        ]..sort((a, b) {
          final byTime = a.at.compareTo(b.at);
          return byTime != 0 ? byTime : a.key.compareTo(b.key);
        });
    final notices = <int, ReminderNotice>{};
    for (final reminder in reminders.take(_gateway.capacity)) {
      var id = _numberOf(reminder.key);
      while (notices.containsKey(id)) {
        id = (id + 1) & _largest;
      }
      final body = text.body(reminder);
      notices[id] = ReminderNotice(
        id: id,
        at: reminder.at,
        title: reminder.title,
        body: body,
        payload: jsonEncode(<String, Object?>{
          ...reminder.subject.encode(),
          'at': reminder.at.millisecondsSinceEpoch,
          // Read by `TimeZoneReceiver.kt`.
          'wall': '${WallDateTime.of(reminder.at)}:00',
          'text': _numberOf('${reminder.title}\n$body'),
        }),
      );
    }
    return notices;
  }

  /// The writer in the language of the app, which outside the widgets has to be
  /// worked out: the setting, else the device's, else English.
  Future<ReminderText> _text() async {
    const languages = AppSettings.supportedLanguageCodes;
    final device = basicLocaleListResolution(PlatformDispatcher.instance.locales, <Locale>[
      for (final code in languages) Locale(code),
    ]);
    final locale = Locale(_services.settings.value.languageCode ?? device.languageCode);
    // Loads the names of the months and weekdays.
    await GlobalMaterialLocalizations.delegate.load(locale);
    final l10n = lookupAppLocalizations(locale);
    if (_described != locale.languageCode) {
      await _gateway.describe(
        name: l10n.remindersChannel,
        description: l10n.remindersChannelDescription,
      );
      _described = locale.languageCode;
    }
    return ReminderText(
      EntryText(l10n, use24Hour: PlatformDispatcher.instance.alwaysUse24HourFormat),
    );
  }

  static const int _largest = 0x7fffffff;

  /// A number for [text] that stays the same from one start to the next
  /// (FNV-1a), within what Android takes.
  static int _numberOf(String text) {
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(text)) {
      hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
    }
    return hash & _largest;
  }
}
