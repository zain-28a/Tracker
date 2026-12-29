import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';

const LogicalDay _rule = LogicalDay();

DateTime _at(int hour, [int minute = 0]) => DateTime(2026, 12, 10, hour, minute);

Entry _minutes(Tracker tracker, int minutes, DateTime at) =>
    logOn(tracker, dec(10), DurationValue(Duration(minutes: minutes)), loggedAt: at);

List<DayCurvePoint>? _curve(List<Tracker> trackers, List<Entry> entries, {DateTime? now}) =>
    dayCurve(
      <TrackerScorer>[for (final t in trackers) TrackerScorer(tracker: t, entries: entries)],
      dec(10),
      logicalDay: _rule,
      now: now ?? DateTime(2026, 12, 20),
    );

double? _ofDay(List<Tracker> trackers, List<Entry> entries) => Adherence.ofDay(<TrackerScorer>[
  for (final t in trackers) TrackerScorer(tracker: t, entries: entries),
], dec(10));

List<(int, double)> _shape(List<DayCurvePoint> curve) => <(int, double)>[
  for (final p in curve) (p.at.hour, p.value),
];

void main() {
  final study = trackerWith(id: 'study');
  final phone = trackerWith(id: 'phone', goal: const Goal.atMost(3600));

  test('rises with the entries and ends on the score of the day', () {
    final entries = <Entry>[_minutes(study, 30, _at(9)), _minutes(study, 15, _at(20))];
    final curve = _curve(<Tracker>[study], entries)!;
    expect(_shape(curve), <(int, double)>[(5, 0), (9, 0.5), (20, 0.75), (5, 0.75)]);
    expect(curve.first.at, _at(5));
    expect(curve.last.at, DateTime(2026, 12, 11, 5));
    expect(curve.last.value, _ofDay(<Tracker>[study], entries));
  });

  test('an upper limit starts whole and falls when it is passed', () {
    final entries = <Entry>[_minutes(phone, 40, _at(10)), _minutes(phone, 80, _at(18))];
    final curve = _curve(<Tracker>[phone], entries)!;
    // The first entry stays within the limit, so only the second is marked.
    expect(_shape(curve), <(int, double)>[(5, 1), (18, 0.5), (5, 0.5)]);
    expect(curve.last.value, _ofDay(<Tracker>[phone], entries));
  });

  test('an upper limit with nothing logged is zero all day, like its score', () {
    final curve = _curve(<Tracker>[phone], const <Entry>[])!;
    expect(curve.map((p) => p.value), everyElement(0));
  });

  test('an entry without a time within its day counts from the start', () {
    final entries = <Entry>[_minutes(study, 30, DateTime(2026, 12, 12, 8))];
    expect(_shape(_curve(<Tracker>[study], entries)!), <(int, double)>[(5, 0.5), (5, 0.5)]);
  });

  test('today stops at now, and later times count there', () {
    final entries = <Entry>[_minutes(study, 30, _at(9)), _minutes(study, 30, _at(23))];
    final curve = _curve(<Tracker>[study], entries, now: _at(15, 30))!;
    expect(curve.last.at, _at(15, 30));
    expect(_shape(curve), <(int, double)>[(5, 0), (9, 0.5), (15, 1)]);
  });

  test('nothing scheduled gives no line', () {
    final later = trackerWith(from: dec(20));
    expect(_curve(<Tracker>[later], const <Entry>[]), isNull);
    expect(_curve(const <Tracker>[], const <Entry>[]), isNull);
  });

  test('the last value is exactly the score of the day, to the last bit', () {
    final trackers = <Tracker>[
      for (var i = 0; i < 7; i++)
        trackerWith(
          id: 't$i',
          goal: switch (i % 3) {
            0 => const Goal.atLeast(7000),
            1 => const Goal.atMost(1100),
            _ => const Goal.between(600, 900),
          },
        ),
    ];
    final entries = <Entry>[
      for (var i = 0; i < 40; i++) _minutes(trackers[i % 7], 3 + i % 11, _at(6 + i % 17, i)),
    ];
    expect(_curve(trackers, entries)!.last.value, _ofDay(trackers, entries));
  });
}
