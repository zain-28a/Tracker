// Writes sample reports to the folder named by REPORT_DUMP, to be read by a
// person. Skipped without it.
import 'dart:io';

import 'package:disciline/domain/reports/reports.dart';
import 'package:flutter_test/flutter_test.dart';

import 'simulated_user.dart';

void main() {
  final folder = Platform.environment['REPORT_DUMP'];
  test('sample reports to read', () {
    for (final language in ReportLanguage.all) {
      final out = StringBuffer();
      var written = 0;
      for (var seed = 1; written < 20; seed++) {
        final user = SimulatedUser(seed * 53 + 2, arabic: language == ReportLanguage.ar);
        final isMonth = seed % 4 == 0;
        final reports = isMonth
            ? user.reports(
                ReportKind.month,
                <DateTime>[DateTime(2026, 10), DateTime(2026, 11)]
                    .map(
                      (d) => user.end.addDays(
                        DateTime.utc(d.year, d.month).difference(DateTime.utc(2026, 12, 26)).inDays,
                      ),
                    )
                    .toList(),
              )
            : user.weekly(count: 2);
        for (final (facts, plan) in reports) {
          if (written++ >= 20) break;
          out
            ..writeln(
              '--- seed $seed ${facts.kind.name} ${facts.span} active ${facts.activeDays} '
              '${ReportPlanner.structures[plan.structure]} ${plan.tone}',
            )
            ..writeln(plan.write(facts, language).plain.replaceAll(RegExp('[\u2068\u2069]'), ''))
            ..writeln();
        }
      }
      File('$folder/reports_${language.code}.txt').writeAsStringSync('$out');
    }
  }, skip: folder == null);
}
