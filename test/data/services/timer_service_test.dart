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
    await service.pause('t');
    wait(30);
    await service.resume('t');
    wait(5);
    final entry = await service.finish('t');
    expect(entry!.values['f'], const DurationValue(Duration(minutes: 15)));
    expect(entry.snapshot, isNotNull);
    expect((await logged()).single, entry);
    expect(await h.repositories.timers.all(), isEmpty);
  });

  test('a time range field gets the start, the end and the pauses', () async {
    await h.addTracker(type: FieldType.timeRange);
    final start = h.clock.now();
    await service.start('t');
    wait(10);
    await service.pause('t');
    wait(5);
    await service.resume('t');
    wait(10);
    final entry = await service.finish('t');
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
    final entry = await service.finish('t');
    expect(entry!.day, dec(11));
    expect(entry.values['f'], const DurationValue(Duration(hours: 1)));
  });

  test('a double tap on finish logs once', () async {
    await h.addTracker();
    await service.start('t');
    wait(10);
    final results = await Future.wait(<Future<Entry?>>[
      service.finish('t'),
      h.services.timerService.finish('t'),
    ]);
    expect(results.whereType<Entry>(), hasLength(1));
    expect(await logged(), hasLength(1));
  });

  test('finishing again after a kill between the two writes logs once', () async {
    await h.addTracker();
    final state = await service.start('t');
    wait(10);
    await service.finish('t');
    await h.repositories.timers.save(state); // As if the clear had not happened.
    await service.finish('t');
    expect(await logged(), hasLength(1));
  });

  test('a tracker is timed once, even when started twice at once', () async {
    await h.addTracker();
    final both = await Future.wait(<Future<TimerState>>[service.start('t'), service.start('t')]);
    expect(both.first, both.last);
    expect(await h.repositories.timers.all(), hasLength(1));
    wait(10);
    await service.pause('t');
    wait(5);
    expect((await service.start('t')).isRunning, isTrue, reason: 'starting it again resumes it');
    await service.discard('t');
    expect(await logged(), isEmpty);
    expect(await h.repositories.timers.all(), isEmpty);
  });

  test('trackers are timed side by side, and shared time counts in full for each', () async {
    await h.addTracker();
    await h.addTracker(id: 'u');
    await service.start('t');
    wait(10);
    await service.start('u');
    wait(20);
    await service.pause('t');
    wait(5);
    final first = await service.finish('t');
    expect((await h.repositories.timers.all()).single.trackerId, 'u');
    wait(5);
    final second = await service.finish('u');
    expect(first!.values['f'], const DurationValue(Duration(minutes: 30)));
    expect(second!.values['f'], const DurationValue(Duration(minutes: 30)));
  });

  test('at 05:00 each live timer keeps the day it started in', () async {
    await h.addTracker();
    await h.addTracker(id: 'u');
    h.goTo(12, 4, 50);
    await service.start('t');
    h.goTo(12, 5, 10);
    await service.start('u');
    h.goTo(12, 6);
    expect((await service.finish('t'))!.day, dec(11));
    expect((await service.finish('u'))!.day, dec(12));
  });

  test('a tracker without a timed field cannot be timed', () async {
    await h.addTracker(type: FieldType.number, goal: const Goal.none());
    await expectLater(service.start('t'), throwsA(isA<NoTimerFieldException>()));
  });

  test('with no live timer every action is harmless', () async {
    await service.pause('t');
    await service.resume('t');
    await service.discard('t');
    expect(await service.finish('t'), isNull);
  });

  test('deleting or archiving the tracker discards its timer', () async {
    await h.addTracker();
    await service.start('t');
    await h.addTracker(id: 'u');
    await service.start('u');
    await h.services.trackerService.archive('t');
    expect((await h.repositories.timers.all()).single.trackerId, 'u');
    await h.services.trackerService.unarchive('t');
    await service.start('t');
    await h.services.trackerService.delete('t');
    expect((await h.repositories.timers.all()).single.trackerId, 'u');
  });
}
