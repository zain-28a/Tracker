// The app's own rules, for the presentation: what a quick line means, what a day
// scores and what a weekly report says. Nothing is written again here, so the
// presentation cannot claim what the app does not do. Compile it with
// `presentation/build.sh`.

import 'dart:convert';
import 'dart:js_interop';

import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/quick_add/quick_add_parser.dart';
import 'package:disciline/domain/reports/reports.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:disciline/domain/tasks/tasks.dart';

@JS('disciline')
external set _engine(JSObject value);

extension type _Engine._(JSObject _) implements JSObject {
  external factory _Engine({JSFunction parse, JSFunction score, JSFunction report});
}

void main() {
  _engine = _Engine(parse: _parse.toJS, score: _score.toJS, report: _report.toJS);
}

/// Reads [line] as the quick add does at [now] (an ISO local time).
String _parse(String line, String now) {
  final read = const QuickAddParser().parse(line, now: DateTime.parse(now));
  Object? moment(QuickAddMoment? m) => m == null
      ? null
      : <String, Object?>{
          'date': '${m.date}',
          'minutes': m.minuteOfDay,
          'instant': m.instant?.toIso8601String(),
        };
  return jsonEncode(<String, Object?>{
    'title': read.title,
    'tokens': <Object?>[
      for (final token in read.tokens)
        <String, Object?>{'start': token.start, 'end': token.end, 'kind': token.kind.name},
    ],
    'start': moment(read.start),
    'deadline': moment(read.deadline),
    'duration': read.duration?.inMinutes,
    'recurrence': read.recurrence?.toJson(),
    'tags': read.tags,
    'priority': read.priority?.name,
  });
}

/// The score of [total] against a goal: `atLeast`, `atMost` or `between`.
double _score(String type, double lower, double upper, double total) => goalScore(switch (type) {
  'atLeast' => Goal.atLeast(lower),
  'atMost' => Goal.atMost(upper),
  _ => Goal.between(lower, upper),
}, total)!;

final LogicalDate _week = LogicalDate(2026, 12, 20);
final DateTime _stamp = DateTime(2026, 11, 22, 12);

Tracker _tracker(String id, String name, Goal goal) => Tracker(
  id: id,
  name: name,
  icon: 'book',
  color: 0xFF7FA2FF,
  fields: <FieldDefinition>[FieldDefinition.duration(id: 'f', name: name)],
  primaryFieldId: 'f',
  goal: goal,
  history: <ConfigRevision>[
    ConfigRevision(
      effectiveFrom: LogicalDate(2026, 11, 22),
      config: ScoringConfig(primaryFieldId: 'f', primaryFieldType: FieldType.duration, goal: goal),
    ),
  ],
  createdAt: _stamp,
  updatedAt: _stamp,
);

// Minutes a day over the four weeks before, the same every time. One short night
// keeps the sleep of the week from being a record in every letter.
const List<int> _studyBefore = <int>[95, 135, 70, 150, 110, 50, 30];
const List<int> _phoneBefore = <int>[130, 110, 125, 100, 118, 160, 170];
const List<int> _phone = <int>[112, 96, 121, 90, 105, 150, 118];
const List<int> _sleepBefore = <int>[430, 445, 410, 460, 440, 520, 500];
const List<int> _sleep = <int>[455, 440, 425, 470, 380, 530, 490];

/// The report of a made-up week in which [minutes] (a JSON list of seven) were
/// studied, in the words of [language], with each day's score.
String _report(String minutes, String language) {
  final arabic = language == 'ar';
  final study = <int>[for (final m in jsonDecode(minutes) as List<Object?>) (m! as num).round()];
  final trackers = <Tracker>[
    _tracker('study', arabic ? 'الدراسة' : 'Study', const Goal.atLeast(2 * 3600)),
    _tracker('phone', arabic ? 'الهاتف' : 'Phone', const Goal.atMost(2 * 3600)),
    _tracker('sleep', arabic ? 'النوم' : 'Sleep', const Goal.between(7 * 3600, 9 * 3600)),
  ];
  final entries = <Entry>[];
  void log(int tracker, LogicalDate day, int minutes) {
    if (minutes <= 0) return;
    final at = DateTime(day.year, day.month, day.day, 20);
    entries.add(
      Entry(
        id: 'e${entries.length}',
        trackerId: trackers[tracker].id,
        day: day,
        loggedAt: at,
        createdAt: at,
        updatedAt: at,
        values: <String, FieldValue>{'f': DurationValue(Duration(minutes: minutes))},
        snapshot: trackers[tracker].currentConfig(dayStartHour: 5),
      ),
    );
  }

  for (var back = 28; back > 0; back--) {
    final day = _week.addDays(-back);
    final i = (28 - back) % 7;
    final sway = (back * 7) % 23 - 11;
    log(0, day, _studyBefore[i] + sway);
    log(1, day, _phoneBefore[i] - sway);
    log(2, day, _sleepBefore[i] + sway);
  }
  for (var i = 0; i < 7; i++) {
    log(0, _week.addDays(i), study[i]);
    log(1, _week.addDays(i), _phone[i]);
    log(2, _week.addDays(i), _sleep[i]);
  }

  final facts = ReportFacts.gather(
    kind: ReportKind.week,
    span: ReportFacts.spanOf(ReportKind.week, _week),
    trackers: trackers,
    entries: entries,
    tasks: const <Task>[],
    sessions: const <TaskSession>[],
    rule: const LogicalDay(),
  )!;
  final text = ReportPlanner.plan(facts).write(facts, ReportLanguage.of(language));
  final scorers = <TrackerScorer>[
    for (final tracker in trackers) TrackerScorer(tracker: tracker, entries: entries),
  ];
  return jsonEncode(<String, Object?>{
    'headline': text.headline,
    'paragraphs': <Object?>[
      for (final paragraph in text.paragraphs)
        <Object?>[for (final sentence in paragraph) sentence.text],
    ],
    'adherence': facts.adherence,
    'days': <Object?>[
      for (final day in Adherence.series(scorers, _week, _week.addDays(6))) day.value,
    ],
  });
}
