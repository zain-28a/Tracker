import 'dart:convert';

import 'package:disciline/domain/export/csv_export.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import '../models/models_json_test.dart' show nineFields, nineValues;

/// A small RFC 4180 reader, so the tests check what a spreadsheet would see.
List<List<String>> parseCsv(String text) {
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < text.length && text[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',' || c == '\n') {
      row.add(cell.toString());
      cell.clear();
      if (c == '\n') {
        rows.add(row);
        row = <String>[];
      }
    } else if (c != '\r') {
      cell.write(c);
    }
  }
  return rows;
}

void main() {
  final category = Category(
    id: 'c',
    name: 'Health, mind',
    createdAt: fixtureInstant,
    updatedAt: fixtureInstant,
  );
  final tracker = trackerWith(categoryId: 'c')
      .copyWith(name: 'القراءة', fields: nineFields, primaryFieldId: 'number');
  final full = minutesOn(trackerWith(), dec(10), 5).copyWith(values: nineValues);

  List<List<String>> table(List<Entry> entries, {List<Tracker>? trackers}) => parseCsv(
    CsvExport.encode(
      entries: entries,
      trackers: trackers ?? <Tracker>[tracker],
      categories: <Category>[category],
    ),
  );
  String cell(List<String> row, String column) => row[CsvExport.columns.indexOf(column)];

  test('the columns are fixed', () {
    expect(
      CsvExport.columns.join(','),
      'entry_id,tracker_id,tracker,category,day,logged_at,kind,'
      'field_id,field,field_type,value,unit,start,end,seconds',
    );
    expect(table(<Entry>[]), <List<String>>[CsvExport.columns]);
  });

  test('one row per value, in field order, every row full width', () {
    final rows = table(<Entry>[full]);
    expect(rows, hasLength(10));
    expect(rows.every((r) => r.length == CsvExport.columns.length), isTrue);
    expect(rows.skip(1).map((r) => cell(r, 'field_id')), nineFields.map((f) => f.id));
    expect(rows.skip(1).map((r) => cell(r, 'value')), <String>[
      '4800', // 90 minutes less a 10 minute pause
      '06:45',
      '4805',
      '12.5',
      'true',
      '6',
      'المكتبة',
      'Home; المكتبة',
      'سطر أول\n"line", two',
    ]);
    expect(cell(rows[1], 'seconds'), '4800');
    expect(cell(rows[1], 'start'), startsWith('2026-12-10T'));
    expect(cell(rows[4], 'unit'), 'pages');
    expect(cell(rows[1], 'tracker'), 'القراءة');
    expect(cell(rows[1], 'category'), 'Health, mind');
    expect(cell(rows[1], 'day'), '2026-12-10');
  });

  test('a skipped day is one row with no value', () {
    final row = table(<Entry>[skipOn(tracker, dec(4))])[1];
    expect(cell(row, 'kind'), 'skip');
    expect(row.sublist(7), everyElement(isEmpty));
  });

  test('ordered by day; deleted and orphan entries left out', () {
    final rows = table(<Entry>[
      skipOn(tracker, dec(9)),
      skipOn(tracker, dec(2)),
      skipOn(tracker, dec(5)).copyWith(deletedAt: fixtureInstant),
      skipOn(trackerWith(id: 'gone'), dec(6)),
    ]);
    expect(rows.skip(1).map((r) => cell(r, 'day')), <String>['2026-12-02', '2026-12-09']);
  });

  test('a value whose field was removed is still exported', () {
    final slim = tracker.copyWith(fields: <FieldDefinition>[nineFields[3]]);
    final rows = table(<Entry>[full], trackers: <Tracker>[slim]);
    expect(rows, hasLength(10));
    expect(cell(rows[1], 'field_id'), 'number');
  });

  test('text that looks like a formula is defused', () {
    final entry = full.copyWith(values: <String, FieldValue>{'text': const TextValue('=1+1')});
    expect(cell(table(<Entry>[entry])[1], 'value'), "'=1+1");
  });

  test('whole numbers have no decimals, however large', () {
    String number(double value) => cell(
      table(<Entry>[
        full.copyWith(values: <String, FieldValue>{'number': NumberValue(value)}),
      ])[1],
      'value',
    );
    expect(number(12), '12');
    expect(number(-0.5), '-0.5');
    expect(double.parse(number(1e300)), 1e300);
  });

  test('bytes start with the UTF-8 mark; lines end with CRLF', () {
    final bytes = CsvExport.encodeBytes(entries: <Entry>[full], trackers: <Tracker>[tracker]);
    expect(bytes.take(3), CsvExport.utf8Bom);
    expect(utf8.decode(bytes.skip(3).toList()), endsWith('\r\n'));
  });
}
