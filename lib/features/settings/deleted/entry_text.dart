import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../domain/models/models.dart';

/// What [entry] recorded, in a few words, so that it can be recognised in a
/// list: its primary value, else the first one it holds. Empty for an entry
/// without values.
String entryText(BuildContext context, Entry entry, Tracker tracker) {
  final primaryId = entry.snapshot?.primaryFieldId ?? tracker.primaryFieldId;
  final id = entry.values.containsKey(primaryId) ? primaryId : entry.values.keys.firstOrNull;
  if (id == null) return '';
  return _valueText(
    context,
    entry.values[id]!,
    tracker.field(id),
    id == primaryId ? entry.snapshot?.unit : null,
  );
}

String _valueText(BuildContext context, FieldValue value, FieldDefinition? field, String? unit) {
  final l10n = context.l10n;
  final use24Hour = MediaQuery.alwaysUse24HourFormatOf(context);
  String clock(int hour, int minute) =>
      AppFormat.clock(hour, minute, use24Hour: use24Hour, am: l10n.timeAm, pm: l10n.timePm);
  String duration(Duration duration) => l10n.durationShort(duration);
  String option(String id) => field?.option(id)?.label ?? '';
  return switch (value) {
    TimeRangeValue() => duration(value.duration),
    DurationValue() => duration(value.duration),
    TimeOfDayValue() => clock(value.hour, value.minute),
    NumberValue() => <String>[
      AppFormat.number(value.value),
      if (unit ?? field?.unit case final unit? when unit.isNotEmpty) unit,
    ].join(' '),
    YesNoValue() => value.value ? l10n.settingsValueYes : l10n.settingsValueNo,
    RatingValue() => AppFormat.ltr('${value.value} / ${field?.ratingMax ?? value.value}'),
    SingleSelectValue() => option(value.optionId),
    MultiSelectValue() => _shorten(
      value.optionIds.map(option).where((label) => label.isNotEmpty).join(' · '),
    ),
    TextValue() => _shorten(value.text),
  };
}

/// [text] on one line, cut so that the date and the days left still fit.
String _shorten(String text) {
  const limit = 28;
  final line = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return line.characters.length <= limit ? line : '${line.characters.take(limit)}…';
}
