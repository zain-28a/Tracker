import 'dart:convert';

import '../models/category.dart';
import '../models/entry.dart';
import '../models/field.dart';
import '../models/field_value.dart';
import '../models/tracker.dart';

/// Writes entries as CSV for spreadsheets.
///
/// The table is **long**: one row per field value, so the columns never
/// change however the user's trackers are built. A skipped-day marker is one
/// row with `kind` = `skip` and empty value columns. An entry with no values
/// is one row with empty field columns.
///
/// Columns, always in this order ([columns]):
///
/// | column | content |
/// | --- | --- |
/// | `entry_id`, `tracker_id` | UUIDs |
/// | `tracker`, `category` | names as written by the user |
/// | `day` | the logical day, `yyyy-MM-dd` |
/// | `logged_at` | local time with UTC offset, ISO 8601 |
/// | `kind` | `log` or `skip` |
/// | `field_id`, `field`, `field_type` | the field the row is about |
/// | `value` | number, `true`/`false`, `HH:mm`, option labels joined by `; `, or text; for time types the same figure as `seconds` or the `HH:mm` time |
/// | `unit` | the unit text of a number field |
/// | `start`, `end` | for time ranges, local time with offset |
/// | `seconds` | for durations and time ranges, the counted seconds |
///
/// Rows are ordered by day, then time logged, then the tracker's field
/// order. Lines end with CRLF and cells are quoted as RFC 4180 asks. Text
/// that a spreadsheet would run as a formula is prefixed with an apostrophe.
abstract final class CsvExport {
  /// The column names, in order.
  static const List<String> columns = <String>[
    'entry_id',
    'tracker_id',
    'tracker',
    'category',
    'day',
    'logged_at',
    'kind',
    'field_id',
    'field',
    'field_type',
    'value',
    'unit',
    'start',
    'end',
    'seconds',
  ];

  /// The UTF-8 byte order mark. Spreadsheet apps need it to read Arabic
  /// text correctly; [encodeBytes] writes it.
  static const List<int> utf8Bom = <int>[0xEF, 0xBB, 0xBF];

  /// The CSV text for [entries]. Entries that are deleted, or whose tracker
  /// is not in [trackers], are left out.
  static String encode({
    required Iterable<Entry> entries,
    required Iterable<Tracker> trackers,
    Iterable<Category> categories = const <Category>[],
  }) {
    final trackerById = <String, Tracker>{for (final t in trackers) t.id: t};
    final categoryById = <String, Category>{for (final c in categories) c.id: c};
    final sorted = <Entry>[
      for (final entry in entries)
        if (entry.deletedAt == null && trackerById.containsKey(entry.trackerId)) entry,
    ]..sort(_byDayThenTime);

    final buffer = StringBuffer()..write(_row(columns));
    for (final entry in sorted) {
      final tracker = trackerById[entry.trackerId]!;
      final head = <String>[
        entry.id,
        tracker.id,
        _text(tracker.name),
        _text(categoryById[tracker.categoryId]?.name ?? ''),
        entry.day.toString(),
        localIso(entry.loggedAt),
        entry.kind.name,
      ];
      final fieldRows = <List<String>>[
        for (final field in tracker.fields)
          if (entry.values[field.id] case final value?) _valueCells(field, value),
        // Values of fields the tracker no longer has are still exported.
        for (final e in entry.values.entries)
          if (tracker.field(e.key) == null)
            _valueCells(FieldDefinition(id: e.key, name: '', type: e.value.type), e.value),
      ];
      if (fieldRows.isEmpty) fieldRows.add(List<String>.filled(8, ''));
      for (final cells in fieldRows) {
        buffer.write(_row(<String>[...head, ...cells]));
      }
    }
    return buffer.toString();
  }

  /// [encode] as UTF-8 bytes with a byte order mark, ready to save as a file.
  static List<int> encodeBytes({
    required Iterable<Entry> entries,
    required Iterable<Tracker> trackers,
    Iterable<Category> categories = const <Category>[],
  }) => <int>[
    ...utf8Bom,
    ...utf8.encode(encode(entries: entries, trackers: trackers, categories: categories)),
  ];

  /// [instant] in local time with its UTC offset: `2026-12-28T19:05:00+03:00`.
  static String localIso(DateTime instant) {
    final local = instant.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    final offset = local.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final minutes = offset.inMinutes.abs();
    return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-${two(local.day)}'
        'T${two(local.hour)}:${two(local.minute)}:${two(local.second)}'
        '$sign${two(minutes ~/ 60)}:${two(minutes % 60)}';
  }

  static int _byDayThenTime(Entry a, Entry b) {
    final byDay = a.day.compareTo(b.day);
    if (byDay != 0) return byDay;
    final byTime = a.loggedAt.compareTo(b.loggedAt);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  }

  /// The eight field columns for one value.
  static List<String> _valueCells(FieldDefinition field, FieldValue value) {
    var text = '';
    var start = '';
    var end = '';
    var seconds = '';
    switch (value) {
      case TimeRangeValue():
        start = localIso(value.start);
        end = localIso(value.end);
        seconds = value.duration.inSeconds.toString();
        text = seconds;
      case DurationValue():
        seconds = value.duration.inSeconds.toString();
        text = seconds;
      case TimeOfDayValue():
        text =
            '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
      case NumberValue():
        text = _number(value.value);
      case YesNoValue():
        text = value.value.toString();
      case RatingValue():
        text = value.value.toString();
      case SingleSelectValue():
        text = _text(field.option(value.optionId)?.label ?? value.optionId);
      case MultiSelectValue():
        final labels = <String>[
          for (final option in field.options)
            if (value.optionIds.contains(option.id)) option.label,
          for (final id in value.optionIds.toList()..sort())
            if (field.option(id) == null) id,
        ];
        text = _text(labels.join('; '));
      case TextValue():
        text = _text(value.text);
    }
    return <String>[
      field.id,
      _text(field.name),
      value.type.name,
      text,
      _text(field.unit ?? ''),
      start,
      end,
      seconds,
    ];
  }

  static String _number(double value) => value == value.truncateToDouble() && value.abs() < 1e15
      ? value.toInt().toString()
      : value.toString();

  /// Guards user text against being run as a spreadsheet formula.
  static String _text(String text) {
    if (text.isEmpty) return text;
    const risky = <String>['=', '+', '-', '@', '\t', '\r'];
    return risky.contains(text[0]) ? "'$text" : text;
  }

  static String _row(List<String> cells) => '${cells.map(_cell).join(',')}\r\n';

  static String _cell(String cell) {
    final needsQuotes =
        cell.contains(',') || cell.contains('"') || cell.contains('\n') || cell.contains('\r');
    return needsQuotes ? '"${cell.replaceAll('"', '""')}"' : cell;
  }
}
