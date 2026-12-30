import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/features/timer_notification/timer_notifier.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/fake_reminders.dart';
import '../../support/fake_timer_notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeTimerNotifications device;
  late FakeReminders permission;
  late DataHarness h;
  late TimerNotifier notifier;

  setUp(() async {
    device = FakeTimerNotifications();
    permission = FakeReminders();
    h = await DataHarness.open(
      settings: const AppSettings(languageCode: 'en'),
      reminders: permission,
      timerNotifications: device,
    );
    notifier = TimerNotifier(h.services)..start();
  });

  tearDown(() async {
    notifier.stop();
    await h.repositories.close();
  });

  /// Lets the streams speak, then waits for the device.
  Future<void> settle() async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await notifier.refresh();
  }

  test('one for each running timer, counting from its time so far', () async {
    await h.addTracker();
    await h.addTracker(id: 'u');
    await settle();
    expect(device.shown, isEmpty);
    expect(permission.asked, 0);

    final timers = h.services.timerService;
    final started = h.clock.now();
    await timers.start('t');
    await timers.start('u');
    await settle();
    expect(device.shown.map((notice) => notice.timer), <String>['tracker:t', 'tracker:u']);
    expect(device.shown.first.since, started.millisecondsSinceEpoch);
    expect(device.finishLabel, 'Finish');
    expect(permission.asked, 1);

    h.goTo(10, 13);
    await timers.pause('t');
    await settle();
    expect(device.shown.map((notice) => notice.timer), <String>['tracker:u']);

    // An hour counted, then half an hour paused.
    h.goTo(10, 13, 30);
    await timers.resume('t');
    await settle();
    final resumed = device.shown.firstWhere((notice) => notice.timer == 'tracker:t');
    expect(resumed.since, DateTime(2026, 12, 10, 12, 30).millisecondsSinceEpoch);

    await timers.finish('t');
    await timers.discard('u');
    await settle();
    expect(device.shown, isEmpty);
    expect(permission.asked, 1);
  });

  test('a task timer, in Arabic', () async {
    await h.services.settings.update((settings) => settings.copyWith(languageCode: 'ar'));
    final tasks = h.services.tasks;
    final essay = await tasks.tasks.save(tasks.tasks.draft(title: 'Essay'));
    await tasks.timers.start(essay.id);
    await settle();
    expect(device.shown.single.title, 'Essay');
    expect(device.shown.single.timer, 'task:${essay.id}');
    expect(device.finishLabel, 'إنهاء');
  });
}
