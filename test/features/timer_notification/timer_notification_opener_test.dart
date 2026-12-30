import 'package:disciline/features/timer_notification/timer_notification_gateway.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/fake_timer_notifications.dart';
import '../../support/test_app.dart';

void main() {
  testWidgets('"Finish" keeps the time of that timer only', (tester) async {
    final device = FakeTimerNotifications();
    final h = (await tester.runAsync(() => DataHarness.open(timerNotifications: device)))!;
    final timer = (await tester.runAsync(() async {
      await h.addTracker();
      return h.services.timerService.start('t');
    }))!;
    h.goTo(10, 13);
    await pumpApp(tester, const SizedBox(), services: h.services);

    Future<void> press(String record) async {
      device.press(TimerTap(timer: 'tracker:t', record: record, finish: true));
      for (var i = 0; i < 60; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    // The notification of an earlier timer of the same tracker.
    await press('gone');
    expect(await tester.runAsync(() => h.repositories.timers.of('t')), isNotNull);

    await press(timer.id);
    expect(await tester.runAsync(() => h.repositories.timers.of('t')), isNull);
    final entries = await tester.runAsync(
      () => h.repositories.entries.inRange(h.services.today, h.services.today),
    );
    expect(entries, hasLength(1));

    // The undo toast goes by itself.
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(h.repositories.close);
  });
}
