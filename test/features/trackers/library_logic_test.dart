// The pure parts of the tracker library: grouping, order, drop places and
// the summary line in both languages.

import 'package:disciline/l10n/app_localizations.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/trackers/library/reorder_geometry.dart';
import 'package:disciline/features/trackers/library/tracker_groups.dart';
import 'package:disciline/features/trackers/library/tracker_summary.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';

Category _category(String id) =>
    Category(id: id, name: id, createdAt: fixtureInstant, updatedAt: fixtureInstant);

List<String> _shape(List<TrackerGroup> groups) => <String>[
  for (final g in groups) '${g.id}:${g.trackers.map((t) => t.id).join(',')}',
];

void main() {
  group('groupTrackers', () {
    final trackers = <Tracker>[
      trackerWith(id: 'a', categoryId: 'health'),
      trackerWith(id: 'b'),
      trackerWith(id: 'c', categoryId: 'study'),
      trackerWith(id: 'd', categoryId: 'gone'),
      trackerWith(id: 'e', categoryId: 'health'),
    ];
    final categories = <Category>[_category('study'), _category('empty'), _category('health')];

    test('follows the order of the categories, trackers without one last', () {
      expect(_shape(groupTrackers(trackers, categories)), <String>[
        'study:c',
        'health:a,e',
        ':b,d',
      ]);
    });

    test('keeps empty categories when asked', () {
      expect(_shape(groupTrackers(trackers, categories, keepEmpty: true)), <String>[
        'study:c',
        'empty:',
        'health:a,e',
        ':b,d',
      ]);
    });
  });

  group('orderAfterMove', () {
    const order = <String>['a', 'x', 'b', 'y', 'c'];

    test('puts the tracker before its new neighbour and leaves the rest alone', () {
      expect(
        orderAfterMove(order, movedId: 'c', groupIds: <String>['a', 'b', 'c'], beforeId: 'b'),
        <String>['a', 'x', 'c', 'b', 'y'],
      );
    });

    test('goes after the last of the group when there is no neighbour below', () {
      expect(orderAfterMove(order, movedId: 'a', groupIds: <String>['x', 'y']), <String>[
        'x',
        'b',
        'y',
        'a',
        'c',
      ]);
    });

    test('goes last when the group is empty', () {
      expect(orderAfterMove(order, movedId: 'x', groupIds: const <String>[]).last, 'x');
    });
  });

  group('dropSlots', () {
    List<GroupMeasure> groups() => <GroupMeasure>[
      const GroupMeasure(
        id: 'g1',
        top: 20,
        rows: <({String id, double height})>[
          (id: 'a', height: 50),
          (id: 'b', height: 60),
          (id: 'c', height: 50),
        ],
      ),
      const GroupMeasure(id: 'g2', top: 220, rows: <({String id, double height})>[]),
      const GroupMeasure(
        id: 'g3',
        top: 300,
        rows: <({String id, double height})>[(id: 'd', height: 50)],
      ),
    ];

    test('lists every place once, at its settled position', () {
      final slots = dropSlots(groups(), 'b', placeholderHeight: 52);
      expect(
        <Object?>[for (final s in slots) (s.groupId, s.beforeId, s.top, s.isHome)],
        <Object?>[
          ('g1', 'a', 20.0, false),
          ('g1', 'c', 70.0, true),
          ('g1', null, 120.0, false),
          ('g2', null, 160.0, false),
          ('g3', 'd', 240.0, false),
          ('g3', null, 290.0, false),
        ],
      );
    });

    test('an emptied group keeps the room of its placeholder', () {
      final slots = dropSlots(<GroupMeasure>[groups()[2], groups()[0]], 'd', placeholderHeight: 52);
      expect(slots.first.isHome, isTrue);
      expect(slots[1].top, 20.0 - 50 + 52);
    });

    test('an empty group is chosen where the eye sees it', () {
      final slots = dropSlots(groups(), 'b', placeholderHeight: 52);
      final home = slots.firstWhere((s) => s.isHome);
      // On screen its placeholder is at 220 until the old place closes.
      expect(nearestSlot(slots, 220, home).groupId, 'g2');
      expect(nearestSlot(slots, 160, home).groupId, 'g2');
    });

    test('the current place holds until another is clearly nearer', () {
      final slots = dropSlots(groups(), 'b', placeholderHeight: 52);
      final home = slots.firstWhere((s) => s.isHome);
      expect(nearestSlot(slots, 95, home), home);
      expect(nearestSlot(slots, 96, home), home);
      expect(nearestSlot(slots, 110, home).beforeId, isNull);
    });
  });

  group('trackerSummary', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ar = lookupAppLocalizations(const Locale('ar'));

    void check(Tracker tracker, String english, String arabic) {
      expect(trackerSummary(tracker, en, use24Hour: false), english);
      expect(trackerSummary(tracker, ar, use24Hour: false), arabic);
    }

    Tracker withField(FieldDefinition field, {Goal goal = const Goal.none(), Schedule? schedule}) =>
        trackerWith(
          goal: goal,
          schedule: schedule,
        ).copyWith(fields: <FieldDefinition>[field], primaryFieldId: field.id, goal: goal);

    test('durations, with a weekly count', () {
      final field = const FieldDefinition.duration(id: 'f', name: 'n');
      check(
        withField(field, goal: const Goal.atLeast(5400), schedule: const Schedule.timesPerWeek(3)),
        'Duration · At least 1 h 30 min · 3 times a week',
        'مدة · \u2067\u200F1 س 30 د\u200F\u2069 على الأقل · 3 مرات في الأسبوع',
      );
      check(
        withField(field, goal: const Goal.atMost(7200), schedule: const Schedule.timesPerWeek(2)),
        'Duration · At most 2 h · Twice a week',
        'مدة · \u2067\u200F2 س\u200F\u2069 على الأكثر · مرتان في الأسبوع',
      );
    });

    test('numbers name their unit once', () {
      final field = const FieldDefinition.number(id: 'f', name: 'n', unit: 'g');
      check(
        withField(field, goal: const Goal.between(90, 120)),
        'Number · 90 to 120 g · Every day',
        'رقم · من 90 إلى 120 g · كل يوم',
      );
      check(withField(field), 'Number (g)', 'رقم (g)');
    });

    test('a time of day reads as a clock', () {
      check(
        withField(
          const FieldDefinition.timeOfDay(id: 'f', name: 'n'),
          goal: const Goal.atMost(7 * 60 + 30),
          schedule: Schedule.everyNDays(2, anchor: dec(1)),
        ),
        'Time of day · By 7:30 AM · Every other day',
        'وقت من اليوم · بحلول 7:30 ص · كل يومين',
      );
    });

    test('yes/no is a goal in itself; weekdays start on Sunday', () {
      check(
        withField(
          const FieldDefinition.yesNo(id: 'f', name: 'n'),
          schedule: const Schedule.weekdays(<int>{1, 7, 3}),
        ),
        'Done or not · Sun, Mon, Wed',
        'تم أو لم يتم · الأحد، الاثنين، الأربعاء',
      );
    });

    test('three weekdays or more in a row read as a range', () {
      const field = FieldDefinition.yesNo(id: 'f', name: 'n');
      check(
        withField(field, schedule: const Schedule.weekdays(<int>{7, 1, 2, 3, 4})),
        'Done or not · Sun to Thu',
        'تم أو لم يتم · الأحد إلى الخميس',
      );
      check(
        withField(field, schedule: const Schedule.weekdays(<int>{7, 1, 3, 4, 5, 6})),
        'Done or not · Sun, Mon, Wed to Sat',
        'تم أو لم يتم · الأحد، الاثنين، الأربعاء إلى السبت',
      );
    });

    test('no goal, no schedule', () {
      check(
        withField(const FieldDefinition.rating(id: 'f', name: 'n', max: 10)),
        'Rating out of 10',
        'تقييم من 10',
      );
    });

    test('Arabic counts take the right form', () {
      expect(
        <String>[
          for (final n in <int>[0, 1, 2, 5, 11, 100]) ar.trackersCount(n),
        ],
        <String>['لا متتبعات', 'متتبع واحد', 'متتبعان', '5 متتبعات', '11 متتبعًا', '100 متتبع'],
      );
      expect(ar.trackersDeletedDaysLeft(2), 'يُزال نهائيًا بعد يومين');
      expect(ar.trackersDeletedDaysLeft(30), 'يُزال نهائيًا بعد 30 يومًا');
      expect(en.trackersDeletedDaysLeft(1), 'Removed for good tomorrow');
    });
  });
}
