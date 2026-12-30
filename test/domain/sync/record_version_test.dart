import 'package:disciline/domain/sync/record_version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final noon = DateTime.utc(2026, 12, 10, 12);
  RecordVersion at(DateTime time, {RecordVersion? on, String device = 'a'}) =>
      RecordVersion.after(on, at: time, device: device);

  test('a change comes after the one it was made on, whatever the clock says', () {
    final first = at(noon);
    final behind = at(noon.subtract(const Duration(days: 400)), on: first, device: '0');
    expect(behind > first, isTrue);
    expect(at(noon, on: behind) > behind, isTrue);
    expect(at(noon.add(const Duration(milliseconds: 1)), on: behind) > behind, isTrue);
  });

  test('versions made apart are ordered by time, then by device', () {
    expect(at(noon.add(const Duration(seconds: 1))) > at(noon, device: 'z'), isTrue);
    expect(at(noon, device: 'b') > at(noon), isTrue);
  });

  test('a purge comes right after its version and before any later change', () {
    final version = at(noon);
    expect(version.purged > version, isTrue);
    expect(at(noon.subtract(const Duration(days: 1)), on: version) > version.purged, isTrue);
    expect(version.purged.unpurged, version);
  });

  test('text and back, in the same order', () {
    final versions = <RecordVersion>[
      at(DateTime.utc(1960)),
      at(noon),
      at(noon).purged,
      at(noon, on: at(noon)),
      at(noon.add(const Duration(days: 1)), device: 'b'),
    ];
    for (final version in versions) {
      expect(RecordVersion.parse('$version'), version);
    }
    expect(<RecordVersion>[...versions.reversed]..sort(), versions);
    expect(() => RecordVersion.parse('nonsense'), throwsFormatException);
  });
}
