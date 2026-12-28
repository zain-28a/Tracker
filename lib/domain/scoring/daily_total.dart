import 'dart:math' as math;

import '../models/entry.dart';
import '../models/field.dart';

/// The total of one field over a day's [entries], in the field type's
/// `MeasureUnit`, or `null` when no entry holds a value for the field.
///
/// How a day's values combine depends on the type:
///
/// * time range, duration, number: they **add up**
/// * yes/no: `1` if any entry says yes, otherwise `0`
/// * rating: the **mean** of the day's ratings
/// * time of day: the value of the **most recently logged** entry
/// * selections and text: no total (`null`)
///
/// Skipped-day markers and deleted entries are ignored.
double? dailyTotal(
  Iterable<Entry> entries, {
  required String fieldId,
  required FieldType type,
  required int dayStartHour,
}) {
  if (!type.isMeasurable) return null;
  final logged = <Entry>[
    for (final entry in entries)
      if (!entry.isSkip && entry.deletedAt == null && entry.values[fieldId]?.type == type) entry,
  ];
  if (logged.isEmpty) return null;
  double measure(Entry entry) => entry.values[fieldId]!.measure(dayStartHour: dayStartHour)!;
  switch (type) {
    case FieldType.timeRange:
    case FieldType.duration:
    case FieldType.number:
      return logged.fold<double>(0, (sum, entry) => sum + measure(entry));
    case FieldType.yesNo:
      return logged.map(measure).reduce(math.max);
    case FieldType.rating:
      return logged.fold<double>(0, (sum, entry) => sum + measure(entry)) / logged.length;
    case FieldType.timeOfDay:
      final latest = logged.reduce((a, b) => b.loggedAt.isAfter(a.loggedAt) ? b : a);
      return measure(latest);
    case FieldType.singleSelect:
    case FieldType.multiSelect:
    case FieldType.text:
      return null;
  }
}
