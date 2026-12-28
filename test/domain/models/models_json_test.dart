import 'dart:convert';

import 'package:disciline/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';

/// Through real JSON text and back, as storage and export do.
Object? viaJson(Object? json) => jsonDecode(jsonEncode(json));

const List<SelectOption> options = <SelectOption>[
  SelectOption(id: 'o1', label: 'Home'),
  SelectOption(id: 'o2', label: 'المكتبة'),
];

const List<FieldDefinition> nineFields = <FieldDefinition>[
  FieldDefinition.timeRange(id: 'range', name: 'Session'),
  FieldDefinition.timeOfDay(id: 'time', name: 'Woke up'),
  FieldDefinition.duration(id: 'duration', name: 'Length'),
  FieldDefinition.number(id: 'number', name: 'Pages', unit: 'pages'),
  FieldDefinition.yesNo(id: 'done', name: 'Done'),
  FieldDefinition.rating(id: 'rating', name: 'Mood', max: 7),
  FieldDefinition.singleSelect(id: 'one', name: 'Place', options: options),
  FieldDefinition.multiSelect(id: 'many', name: 'Places', options: options),
  FieldDefinition.text(id: 'text', name: 'Note'),
];

final Map<String, FieldValue> nineValues = <String, FieldValue>{
  'range': TimeRangeValue(
    start: DateTime.utc(2026, 12, 10, 8),
    end: DateTime.utc(2026, 12, 10, 9, 30),
    paused: const Duration(minutes: 10),
  ),
  'time': const TimeOfDayValue.at(6, 45),
  'duration': const DurationValue(Duration(minutes: 80, seconds: 5)),
  'number': const NumberValue(12.5),
  'done': const YesNoValue(true),
  'rating': const RatingValue(6),
  'one': const SingleSelectValue('o2'),
  'many': const MultiSelectValue(<String>{'o2', 'o1'}),
  'text': const TextValue('سطر أول\n"line", two'),
};

Matcher rejects(String path) =>
    throwsA(isA<ModelFormatException>().having((e) => e.path, 'path', path));

void main() {
  test('the nine field types and their values cover every FieldType', () {
    expect(nineFields.map((f) => f.type).toSet(), FieldType.values.toSet());
    expect(nineValues.values.map((v) => v.type).toSet(), FieldType.values.toSet());
  });

  group('round trips through JSON', () {
    test('a tracker with every field type and setting', () {
      final config = ScoringConfig(
        primaryFieldId: 'number',
        primaryFieldType: FieldType.number,
        goal: const Goal.between(10, 20),
        unit: 'pages',
        schedule: const Schedule.weekdays(<int>{1, 5}),
        dayStartHour: 4,
      );
      final tracker = Tracker(
        id: 't',
        name: 'القراءة',
        icon: 'book',
        color: 0xFF112233,
        categoryId: 'c',
        fields: nineFields,
        primaryFieldId: 'number',
        entryMode: EntryMode.once,
        goal: const Goal.between(10, 20),
        schedule: const Schedule.weekdays(<int>{1, 5}),
        showOnTimeline: false,
        archivedAt: DateTime.utc(2026, 12, 20),
        sortOrder: 3,
        history: <ConfigRevision>[
          ConfigRevision(effectiveFrom: dec(1), config: config),
          ConfigRevision.paused(effectiveFrom: dec(20)),
        ],
        createdAt: fixtureInstant,
        updatedAt: DateTime.utc(2026, 12, 20, 1, 2, 3, 4, 5),
        deletedAt: DateTime.utc(2026, 12, 21),
      );
      final back = Tracker.fromJson(viaJson(tracker.toJson()));
      expect(back, tracker);
      expect(back.hashCode, tracker.hashCode);
    });

    test('an entry with a value of every type and a snapshot', () {
      final entry = Entry(
        id: 'e',
        trackerId: 't',
        day: dec(10),
        loggedAt: DateTime.utc(2026, 12, 10, 9, 30),
        values: nineValues,
        snapshot: trackerWith().currentConfig(dayStartHour: 5),
        createdAt: fixtureInstant,
        updatedAt: fixtureInstant,
        deletedAt: fixtureInstant,
      );
      expect(Entry.fromJson(viaJson(entry.toJson())), entry);
    });

    test('a skipped-day marker', () {
      final marker = skipOn(trackerWith(), dec(3));
      final back = Entry.fromJson(viaJson(marker.toJson()));
      expect(back, marker);
      expect(back.isSkip, isTrue);
    });

    test('a category', () {
      final category = Category(
        id: 'c',
        name: 'صحة',
        sortOrder: 2,
        createdAt: fixtureInstant,
        updatedAt: fixtureInstant,
      );
      expect(Category.fromJson(viaJson(category.toJson())), category);
    });

    test('every goal and schedule', () {
      for (final goal in const <Goal>[
        Goal.none(),
        Goal.atLeast(1),
        Goal.atMost(2.5),
        Goal.between(1, 2),
      ]) {
        final tracker = trackerWith(type: FieldType.number, goal: goal);
        expect(Tracker.fromJson(viaJson(tracker.toJson())).goal, goal);
      }
      for (final schedule in <Schedule?>[
        null,
        const Schedule.daily(),
        const Schedule.weekdays(<int>{7, 1}),
        const Schedule.timesPerWeek(3),
        Schedule.everyNDays(4, anchor: dec(2)),
      ]) {
        final tracker = trackerWith(schedule: schedule);
        expect(Tracker.fromJson(viaJson(tracker.toJson())).schedule, schedule);
      }
    });
  });

  group('copyWith', () {
    test('changes only what is given', () {
      final tracker = trackerWith(categoryId: 'c', schedule: const Schedule.daily());
      expect(tracker.copyWith(), tracker);
      expect(tracker.copyWith(name: 'New').categoryId, 'c');
    });
    test('null clears an optional value', () {
      final tracker = trackerWith(categoryId: 'c', schedule: const Schedule.daily());
      final cleared = tracker.copyWith(categoryId: null, schedule: null);
      expect(cleared.categoryId, isNull);
      expect(cleared.schedule, isNull);
      expect(nineFields[3].copyWith(unit: null).unit, isNull);
      expect(nineFields[3].copyWith(name: 'x').unit, 'pages');
    });
  });

  group('bad data is refused, naming the place', () {
    JsonMap trackerJson() => viaJson(trackerWith().toJson())! as JsonMap;
    JsonMap entryJson() => viaJson(minutesOn(trackerWith(), dec(1), 5).toJson())! as JsonMap;

    test('not an object', () => expect(() => Tracker.fromJson(3), rejects(r'$')));
    test('missing id', () {
      expect(() => Tracker.fromJson(trackerJson()..remove('id')), rejects(r'$.id'));
    });
    test('a primary field that does not exist', () {
      expect(
        () => Tracker.fromJson(trackerJson()..['primaryFieldId'] = 'x'),
        rejects(r'$.primaryFieldId'),
      );
    });
    test('an unknown field type', () {
      final json = trackerJson();
      ((json['fields']! as List<Object?>).first! as JsonMap)['type'] = 'colour';
      expect(() => Tracker.fromJson(json), rejects(r'$.fields[0].type'));
    });
    test('a reversed goal, except for a time of day', () {
      final reversed = <String, Object?>{'type': 'between', 'lower': 5, 'upper': 1};
      expect(() => Tracker.fromJson(trackerJson()..['goal'] = reversed), rejects(r'$.goal'));
      final bedtime = trackerWith(type: FieldType.timeOfDay, goal: const Goal.between(1380, 60));
      expect(Tracker.fromJson(viaJson(bedtime.toJson())), bedtime);
    });
    test('a schedule out of range', () {
      final eight = <String, Object?>{'type': 'timesPerWeek', 'count': 8};
      expect(() => Tracker.fromJson(trackerJson()..['schedule'] = eight), rejects(r'$.schedule'));
    });
    test('an impossible day', () {
      expect(() => Entry.fromJson(entryJson()..['day'] = '2026-02-30'), rejects(r'$.day'));
    });
    test('values out of range', () {
      void refuse(JsonMap value, String key) => expect(
        () => Entry.fromJson(entryJson()..['values'] = <String, Object?>{'f': value}),
        rejects('\$.values.f.$key'),
      );
      refuse(<String, Object?>{'type': 'duration', 'seconds': -1}, 'seconds');
      refuse(<String, Object?>{'type': 'timeOfDay', 'minutes': 1440}, 'minutes');
      refuse(<String, Object?>{
        'type': 'timeRange',
        'start': '2026-12-01T10:00:00Z',
        'end': '2026-12-01T09:00:00Z',
      }, 'end');
      refuse(<String, Object?>{
        'type': 'timeRange',
        'start': '2026-12-01T09:00:00Z',
        'end': '2026-12-01T10:00:00Z',
        'pausedSeconds': -5,
      }, 'pausedSeconds');
    });
  });

  group('Tracker.validate', () {
    test('a sound tracker has no issues', () => expect(trackerWith().validate(), isEmpty));
    test('reports every problem at once', () {
      final tracker = trackerWith().copyWith(
        name: ' ',
        fields: const <FieldDefinition>[
          FieldDefinition.text(id: 'f', name: ''),
          FieldDefinition.rating(id: 'f', name: 'r', max: 11),
          FieldDefinition.singleSelect(id: 's', name: 's', options: <SelectOption>[]),
        ],
        goal: const Goal.atLeast(-1),
        schedule: const Schedule.weekdays(<int>{}),
      );
      expect(tracker.validate(), <TrackerIssue>{
        TrackerIssue.nameMissing,
        TrackerIssue.duplicateFieldId,
        TrackerIssue.fieldNameMissing,
        TrackerIssue.ratingMaxOutOfRange,
        TrackerIssue.optionsMissing,
        TrackerIssue.goalNeedsMeasurableField,
        TrackerIssue.goalOutOfRange,
        TrackerIssue.scheduleOutOfRange,
      });
    });
    test('missing fields and a missing primary field', () {
      expect(
        trackerWith(goal: const Goal.none()).copyWith(fields: <FieldDefinition>[]).validate(),
        <TrackerIssue>{TrackerIssue.noFields},
      );
      expect(trackerWith().copyWith(primaryFieldId: 'x').validate(), <TrackerIssue>{
        TrackerIssue.primaryFieldMissing,
      });
    });
  });

  group('validateEntryValues', () {
    final tracker = trackerWith().copyWith(fields: nineFields, primaryFieldId: 'duration');
    void refuses(Map<String, FieldValue> values, EntryIssue issue) => expect(
      () => validateEntryValues(tracker, values),
      throwsA(isA<EntryValidationException>().having((e) => e.issue, 'issue', issue)),
    );
    test('accepts a fitting value for every type', () {
      validateEntryValues(tracker, nineValues);
    });
    test('refuses what does not fit', () {
      refuses(<String, FieldValue>{'x': const YesNoValue(true)}, EntryIssue.unknownField);
      refuses(<String, FieldValue>{'number': const YesNoValue(true)}, EntryIssue.wrongType);
      refuses(<String, FieldValue>{'rating': const RatingValue(0)}, EntryIssue.ratingOutOfRange);
      refuses(<String, FieldValue>{'rating': const RatingValue(8)}, EntryIssue.ratingOutOfRange);
      refuses(<String, FieldValue>{'one': const SingleSelectValue('x')}, EntryIssue.unknownOption);
      refuses(<String, FieldValue>{
        'number': const NumberValue(double.nan),
      }, EntryIssue.valueOutOfRange);
      refuses(<String, FieldValue>{
        'duration': const DurationValue(Duration(seconds: -1)),
      }, EntryIssue.valueOutOfRange);
    });
  });
}
