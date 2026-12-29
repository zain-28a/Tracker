import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/features/analytics/analytics_screen.dart';
import 'package:disciline/features/insights/compare_screen.dart';
import 'package:disciline/features/insights/records_screen.dart';
import 'package:disciline/features/insights/relations_screen.dart';
import 'package:disciline/features/insights/rhythm_screen.dart';
import 'package:disciline/features/insights/task_insights_screen.dart';
import 'package:disciline/features/insights/trend_screen.dart';
import 'package:disciline/features/reports/reports_archive_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';
import '../reports/seeded.dart';

void main() {
  const words = <String, Map<String, String>>{
    'en': <String, String>{
      'back': 'Back',
      'section': 'Beyond this period',
      'Trend': 'Trend',
      'Rhythm': 'Rhythm',
      'Records': 'Records',
      'Relations': 'Relations',
      'Compare': 'Compare',
      'Reports': 'Reports',
      'Tasks': 'Tasks',
    },
    'ar': <String, String>{
      'back': 'رجوع',
      'section': 'ما وراء هذه الفترة',
      'Trend': 'الاتجاه',
      'Rhythm': 'الإيقاع',
      'Records': 'الأرقام القياسية',
      'Relations': 'العلاقات',
      'Compare': 'المقارنة',
      'Reports': 'التقارير',
      'Tasks': 'المهام',
    },
  };
  const pages = <String, Type>{
    'Reports': ReportsArchiveScreen,
    'Trend': TrendScreen,
    'Rhythm': RhythmScreen,
    'Records': RecordsScreen,
    'Relations': RelationsScreen,
    'Compare': CompareScreen,
    'Tasks': TaskInsightsScreen,
  };

  for (final MapEntry(key: language, value: w) in words.entries) {
    for (final size in const <Size>[Size(390, 844), Size(1280, 800)]) {
      testWidgets('$language ${size.width.round()}: each tile opens its page and back returns', (
        tester,
      ) async {
        final services = await seededServices(tester, language: language, size: size);
        await pumpApp(tester, const AnalyticsScreen(), services: services);
        await settle(tester);

        for (final MapEntry(key: name, value: page) in pages.entries) {
          final label = find.bySemanticsLabel(RegExp('^${w[name]}'));
          final title = name == 'Tasks' || name == 'Reports' ? find.text(w[name]!) : label;
          await tester.ensureVisible(title.first);
          await tester.pump();
          await tester.tap(title.first);
          await settle(tester);
          expect(find.byType(page), findsOneWidget, reason: name);
          expect(tester.takeException(), isNull, reason: name);
          if (name == 'Rhythm') {
            // The share comes first, then the hours it falls in.
            final peak = language == 'en'
                ? RegExp(r'^\W*\d+%\W* falls in ')
                : RegExp(r'^يقع \W*\d+%');
            expect(find.textContaining(peak), findsOneWidget);
          }

          await tester.tap(find.bySemanticsLabel(w['back']!).last);
          await settle(tester);
          expect(find.byType(page), findsNothing, reason: name);
        }
      });
    }

    testWidgets('$language: nothing is offered before the first record', (tester) async {
      final services = (await tester.runAsync(
        () async => testServices(
          clock: FixedClock(DateTime(2026, 12, 27, 10)),
          repositories: await SembastRepositories.inMemory(),
          settings: AppSettings(languageCode: language),
        ),
      ))!;
      await pumpApp(tester, const AnalyticsScreen(), services: services);
      await settle(tester);
      expect(find.text(w['section']!), findsNothing);
    });

    testWidgets('$language: every page stands without any record', (tester) async {
      final services = (await tester.runAsync(
        () async => testServices(
          repositories: await SembastRepositories.inMemory(),
          settings: AppSettings(languageCode: language),
        ),
      ))!;
      for (final page in const <Widget>[TaskInsightsScreen(), ReportsArchiveScreen()]) {
        await pumpApp(tester, page, services: services);
        await settle(tester);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
