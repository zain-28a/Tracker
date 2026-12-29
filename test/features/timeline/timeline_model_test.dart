import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/tasks/timer/live_timer.dart';
import 'package:disciline/features/timeline/timeline_model.dart';
import 'package:disciline/ui/timeline/timeline.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';

void main() {
  const rule = LogicalDay();
  final now = DateTime(2026, 12, 10, 12);
  final created = DateTime(2026, 12);

  Task task(String id, {TaskDate? work, TaskDate? deadline, Duration? estimate}) => Task(
    id: id,
    title: id,
    workDate: work,
    deadline: deadline,
    estimate: estimate,
    createdAt: created,
    updatedAt: created,
  );

  Entry entry(
    String id,
    FieldValue value, {
    String tracker = 't',
    LogicalDate? day,
    DateTime? at,
  }) => Entry(
    id: id,
    trackerId: tracker,
    day: day ?? dec(10),
    loggedAt: at ?? DateTime(2026, 12, 10, 9),
    createdAt: created,
    updatedAt: created,
    values: <String, FieldValue>{'f': value},
  );

  TimelineModel model({
    List<Tracker>? trackers,
    List<Entry> entries = const [],
    List<TaskSession> sessions = const [],
    List<Task> tasks = const [],
    List<LiveTimer> live = const <LiveTimer>[],
    TimelinePreview? preview,
  }) => TimelineModel.of(
    rule: rule,
    now: now,
    trackers: trackers ?? [trackerWith(id: 't', type: FieldType.timeRange)],
    entries: entries,
    sessions: sessions,
    lists: const [],
    tasks: tasks,
    appointments: const [],
    live: live,
    preview: preview,
  );

  final range = TimeRangeValue(
    start: DateTime(2026, 12, 10, 8),
    end: DateTime(2026, 12, 10, 9, 30),
  );

  test('logged hours are sections; a tracker kept off the timeline is not there', () {
    final hidden = trackerWith(
      id: 'sleep',
      type: FieldType.timeRange,
    ).copyWith(showOnTimeline: false);
    final result = model(
      trackers: [
        trackerWith(id: 't', type: FieldType.timeRange),
        hidden,
      ],
      entries: [
        entry('a', range),
        entry('b', range, tracker: 'sleep'),
      ],
    );
    expect([for (final span in result.data.spans) span.id], ['entry:a:f']);
    final span = result.data.spans.single;
    expect((span.start, span.end), (range.start, range.end));
    // Inside its day and not in the future.
    expect(span.bounds, (DateTime(2026, 12, 10, 5), now));
    expect(result['entry:a:f'], isA<LoggedItem>());
  });

  test('what took no time is a moment, and only its day when filled in later', () {
    final result = model(
      entries: [
        entry('a', const NumberValue(3)),
        entry('b', const NumberValue(3), day: dec(8)),
        entry('c', const TimeOfDayValue(23 * 60)),
        entry('d', const TimeOfDayValue(60)),
      ],
    );
    final [a, b, c, d] = result.data.points;
    expect(a.kind, TimelinePointKind.log);
    expect((a.start, a.allDay), (DateTime(2026, 12, 10, 9), false));
    expect((rule.dateOf(b.start), b.allDay), (dec(8), true));
    expect(c.start, DateTime(2026, 12, 10, 23));
    // One in the morning is still the night of the 10th.
    expect(d.start, DateTime(2026, 12, 11, 1));
  });

  test('a session logged to a tracker shows once', () {
    TaskSession session(String id, String? entryId) => TaskSession(
      id: id,
      taskId: 'x',
      day: dec(10),
      startedAt: range.start,
      endedAt: range.end,
      elapsed: range.duration,
      createdAt: created,
      updatedAt: created,
      entryId: entryId,
    );
    final result = model(
      entries: [entry('a', range)],
      tasks: [task('x')],
      sessions: [session('one', 'a'), session('two', null)],
    );
    expect([for (final span in result.data.spans) span.id], ['entry:a:f', 'session:two']);
  });

  test('tasks: planned, with a length, by deadline alone, or not at all', () {
    final result = model(
      tasks: [
        task('timed', work: TaskDate(dec(11), minutes: 600), estimate: const Duration(hours: 1)),
        task('day', work: TaskDate(dec(11)), deadline: TaskDate(dec(12))),
        task('due', deadline: TaskDate(dec(12), minutes: 900)),
        task('loose'),
      ],
    );
    final [timed, day, due] = result.data.points;
    expect(timed.end, DateTime(2026, 12, 11, 11));
    expect(day.allDay, isTrue);
    expect(rule.dateOf(day.deadline!), dec(12));
    expect((due.kind, due.start), (TimelinePointKind.deadline, DateTime(2026, 12, 12, 15)));
    expect(result['task:loose'], isNull);
  });

  test('the live timer grows until it is paused', () {
    final timed = task('x');
    final timer = TaskTimer.start(
      id: 'live',
      taskId: 'x',
      now: now.subtract(const Duration(hours: 1)),
      logicalDay: rule,
    );
    LiveTaskTimer live(TaskTimer timer) => LiveTaskTimer(timer, timed, const Color(0xFFFFFFFF));
    expect(model(live: <LiveTimer>[live(timer)]).data.spans.single.end, isNull);
    final other = task('other');
    final both = model(
      live: <LiveTimer>[
        live(timer),
        LiveTaskTimer(
          TaskTimer.start(id: 'o', taskId: 'other', now: now, logicalDay: const LogicalDay()),
          other,
          const Color(0xFFFFFFFF),
        ),
      ],
    );
    expect(both.data.spans.map((span) => span.end), <DateTime?>[null, null]);
    expect(both.data.spans.map((span) => span.id).toSet(), hasLength(2));
    expect(model(live: <LiveTimer>[live(timer.pause(now))]).data.spans.single.end, now);
  });

  test('a preview moves one item only', () {
    final start = DateTime(2026, 12, 10, 6);
    final result = model(
      entries: [entry('a', range), entry('b', range)],
      preview: (id: 'entry:b:f', start: start, end: start.add(const Duration(hours: 1))),
    );
    expect([for (final span in result.data.spans) span.start], [range.start, start]);
  });

  test('the window covers what is on screen with room to spare', () {
    final (first, last) = TimelineModel.windowFor(dec(1), dec(31));
    expect((first, last), (LogicalDate(2026, 1, 1), LogicalDate(2027, 12, 31)));
  });

  test('time on a task that was logged as an amount shows once', () {
    final session = TaskSession(
      id: 's',
      taskId: 'a',
      day: dec(10),
      startedAt: DateTime(2026, 12, 10, 8),
      endedAt: DateTime(2026, 12, 10, 9),
      elapsed: const Duration(hours: 1),
      entryId: 's',
      createdAt: created,
      updatedAt: created,
    );
    final logged = entry('s', const DurationValue(Duration(hours: 1)));
    final both = model(
      trackers: [trackerWith()],
      entries: [logged],
      sessions: [session],
      tasks: [task('a')],
    );
    expect(both.data.spans.single.id, 'session:s');
    expect(both.data.points, isEmpty);
    // Without its task only the entry is left to tell of it.
    final alone = model(trackers: [trackerWith()], entries: [logged], sessions: [session]);
    expect(alone.data.spans, isEmpty);
    expect(alone.data.points.single.id, 'entry:s');
  });
}
