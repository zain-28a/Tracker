import 'package:disciline/data/services/services.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';

void main() {
  late DataHarness h;
  late TimerService service;

  setUp(() async {
    h = await DataHarness.open();
    service = h.services.timerService;
  });
  tearDown(() => h.repositories.close());

  void wait(int minutes) => h.clock.advance(Duration(minutes: minutes));
  Future<List<Entry>> logged() => h.repositories.entries.forTracker('t');

  test('start, pause, resume, finish: the counted time becomes an entry', () async {
    await h.addTracker();
    await service.start('t');
    wait(10);
    await service.pause();
    wait(30);
    await service.resume();
    wait(5);
    final entry = await service.finish();
    expect(entry!.values['f'], const DurationValue(Duration(minutes: 15)));
    expect(entry.snapshot, isNotNull);
    expect((await logged()).single, entry);
    expect(await h.repositories.timer.get(), isNull);
  });

  test('a time range field gets the start, the end and the pauses', () async {
    await h.addTracker(type: FieldType.timeRange);
    final start = h.clock.now();
    await service.start('t');
    wait(10);
    await service.pause();
    wait(5);
    await service.resume();
    wait(10);
    final entry = await service.finish();
    expect(
      entry!.values['f'],
      TimeRangeValue(start: start, end: h.clock.now(), paused: const Duration(minutes: 5)),
    );
  });

  test('a session across 05:00 is logged for the day it started in', () async {
    await h.addTracker();
    h.goTo(12, 4, 30);
    await service.start('t');
    h.goTo(12, 5, 30);
    final entry = await service.finish();
    expect(entry!.day, dec(11));
    expect(entry.values['f'], const DurationValue(Duration(hours: 1)));
  });

  test('a double tap on finish logs once', () async {
    await h.addTracker();
    await service.start('t');
    wait(10);
    final results = await Future.wait(<Future<Entry?>>[
      service.finish(),
      h.services.timerService.finish(),
    ]);
    expect(results.whereType<Entry>(), hasLength(1));
    expect(await logged(), hasLength(1));
  });

  test('finishing again after a kill between the two writes logs once', () async {
    await h.addTracker();
    final state = await service.start('t');
    wait(10);
    await service.finish();
    await h.repositories.timer.save(state); // As if the clear had not happened.
    await service.finish();
    expect(await logged(), hasLength(1));
  });

  test('one timer at a time, even when started twice at once', () async {
    await h.addTracker();
    await service.start('t');
    await expectLater(service.start('t'), throwsA(isA<TimerBusyException>()));
    await service.discard();
    expect(await logged(), isEmpty);
    final second = service.start('t');
    final third = expectLater(service.start('t'), throwsA(isA<TimerBusyException>()));
    await second;
    await third;
  });

  test('a tracker without a timed field cannot be timed', () async {
    await h.addTracker(type: FieldType.number, goal: const Goal.none());
    await expectLater(service.start('t'), throwsA(isA<NoTimerFieldException>()));
  });

  test('with no live timer every action is harmless', () async {
    await service.pause();
    await service.resume();
    await service.discard();
    expect(await service.finish(), isNull);
  });

  test('deleting or archiving the tracker discards its timer', () async {
    await h.addTracker();
    await service.start('t');
    await h.services.trackerService.archive('t');
    expect(await h.repositories.timer.get(), isNull);
    await h.services.trackerService.unarchive('t');
    await service.start('t');
    await h.services.trackerService.delete('t');
    expect(await h.repositories.timer.get(), isNull);
  });
}
