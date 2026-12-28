import 'dart:convert';

import 'package:disciline/core/time/clock.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';

void main() {
  final t0 = DateTime(2026, 12, 10, 9);
  DateTime after(int minutes) => t0.add(Duration(minutes: minutes));
  Duration min(int minutes) => Duration(minutes: minutes);
  TimerState startAt(DateTime now) => TimerState.start(
    id: 'timer',
    trackerId: 't',
    fieldId: 'f',
    now: now,
    logicalDay: const LogicalDay(),
  );
  TimerState restart(TimerState state) => TimerState.fromJson(jsonDecode(jsonEncode(state)));

  test('elapsed follows the clock, not a counter', () {
    final clock = FixedClock(t0);
    final state = startAt(clock.now());
    expect(state.elapsedAt(clock), Duration.zero);
    clock.advance(min(25));
    expect(state.elapsedAt(clock), min(25));
  });

  test('a pause stops the count and a resume continues it', () {
    var state = startAt(t0).pause(after(10));
    expect(state.isPaused, isTrue);
    expect(state.elapsed(after(60)), min(10));
    state = state.resume(after(60));
    expect(state.isRunning, isTrue);
    expect(state.elapsed(after(65)), min(15));
    state = state.pause(after(70)).resume(after(80)).pause(after(81));
    expect(state.elapsed(after(500)), min(21));
  });

  test('pausing twice or resuming twice changes nothing', () {
    final running = startAt(t0);
    expect(running.resume(after(5)), same(running));
    final paused = running.pause(after(5));
    expect(paused.pause(after(9)), same(paused));
  });

  test('survives a restart, running and paused', () {
    final running = restart(startAt(t0).pause(after(10)).resume(after(20)));
    expect(running, startAt(t0).pause(after(10)).resume(after(20)));
    expect(running.elapsed(after(50)), min(40));
    final paused = restart(running.pause(after(50)));
    expect(paused.elapsed(after(9999)), min(40));
    expect(paused.resume(after(60)).elapsed(after(61)), min(41));
  });

  test('finish while running ends now; pauses are remembered', () {
    final session = startAt(t0).pause(after(10)).resume(after(20)).finish(after(50));
    expect(session.elapsed, min(40));
    expect(session.paused, min(10));
    expect(session.endedAt, after(50));
    final range = session.toValue(FieldType.timeRange) as TimeRangeValue;
    expect(range.duration, min(40));
    expect(session.toValue(FieldType.duration), DurationValue(min(40)));
    expect(() => session.toValue(FieldType.number), throwsArgumentError);
  });

  test('finish while paused ended at the pause', () {
    final session = startAt(t0).pause(after(10)).finish(after(300));
    expect(session.endedAt, after(10));
    expect(session.elapsed, min(10));
    expect(session.paused, Duration.zero);
  });

  test('a session across 05:00 belongs whole to the day it started in', () {
    final start = DateTime(2026, 12, 10, 4, 50);
    final session = startAt(start).finish(DateTime(2026, 12, 10, 6, 10));
    expect(session.day, dec(9));
    expect(session.elapsed, min(80));
    expect(startAt(DateTime(2026, 12, 10, 5)).day, dec(10));
  });

  test('a device clock set back never gives negative time', () {
    final state = startAt(t0);
    expect(state.elapsed(after(-30)), Duration.zero);
    final session = state.finish(after(-30));
    expect(session.elapsed, Duration.zero);
    expect(session.endedAt, t0);
  });
}
