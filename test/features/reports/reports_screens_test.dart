import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/reports/reports.dart';
import 'package:disciline/features/reports/report_screen.dart';
import 'package:disciline/features/reports/reports_archive_screen.dart';
import 'package:disciline/features/reports/week_review_screen.dart';
import 'package:disciline/features/reports/widgets/report_letter.dart';
import 'package:disciline/features/reports/widgets/week_review_tile.dart';
import 'package:disciline/features/settings/backup/backup_files.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';
import 'seeded.dart';

/// Keeps what would have been saved.
class _Files implements BackupFiles {
  final Map<String, Uint8List> saved = <String, Uint8List>{};

  @override
  bool get downloads => false;

  @override
  Future<bool> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    saved[fileName] = bytes;
    return true;
  }

  @override
  Future<Uint8List?> openJson() async => null;
}

void main() {
  const words = <String, Map<String, String>>{
    'en': <String, String>{
      'copy': 'Copy text',
      'copied': 'Copied',
      'image': 'Save image',
      'saved': 'Saved',
      'monthly': 'Monthly',
      'next': 'Next',
      'finish': 'Finish',
      'back': 'Back',
      'start': 'Start',
      'dismiss': 'Dismiss the review',
      'undo': 'Undo',
    },
    'ar': <String, String>{
      'copy': 'نسخ النص',
      'copied': 'نُسخ النص',
      'image': 'حفظ صورة',
      'saved': 'حُفظت الصورة',
      'monthly': 'شهرية',
      'next': 'التالي',
      'finish': 'إنهاء المراجعة',
      'back': 'رجوع',
      'start': 'بدء المراجعة',
      'dismiss': 'تجاهل المراجعة',
      'undo': 'تراجع',
    },
  };
  final week = LogicalDate(2026, 12, 20);

  for (final MapEntry(key: language, value: w) in words.entries) {
    group(language, () {
      testWidgets('a report is read, copied and saved as a picture', (tester) async {
        final services = await seededServices(tester, language: language);
        final copied = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
          call,
        ) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map<Object?, Object?>)['text']! as String);
          }
          return null;
        });
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        final files = _Files();
        await pumpApp(
          tester,
          ReportScreen(kind: ReportKind.week, first: week, files: files),
          services: services,
        );
        await settle(tester);
        expect(find.byType(ReportLetter), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text(w['copy']!));
        await tester.pump();
        await tester.tap(find.text(w['copy']!));
        await tester.pump();
        expect(find.text(w['copied']!), findsOneWidget);
        expect(copied.single, isNot(contains('{')));

        await tester.ensureVisible(find.text(w['image']!));
        await tester.pump();
        await tester.tap(find.text(w['image']!));
        await settle(tester);
        expect(files.saved.keys.single, 'disciline-week-2026-12-20.png');
        expect(files.saved.values.single.take(4), <int>[0x89, 0x50, 0x4E, 0x47]);
        await tester.pump(const Duration(seconds: 4));
      });

      testWidgets('the archive lists weeks and months and opens one', (tester) async {
        final services = await seededServices(tester, language: language);
        await pumpApp(tester, const ReportsArchiveScreen(), services: services);
        await settle(tester);
        await settle(tester);
        final kept = (await tester.runAsync(services.repositories.writtenReports.all))!;
        final latest = kept.firstWhere((report) => report.first == week);
        expect(find.text(latest.titles[language]!), findsWidgets);

        await tester.tap(find.text(w['monthly']!).first);
        await settle(tester);
        await settle(tester);
        final months = (await tester.runAsync(services.repositories.writtenReports.all))!
            .where((report) => report.kind == ReportKind.month)
            .toList();
        expect(months, isNotEmpty);

        await tester.tap(find.text(months.last.titles[language]!).first);
        await settle(tester);
        expect(find.byType(ReportScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('the review goes step by step and keeps what was written', (tester) async {
        final services = await seededServices(tester, language: language);
        await pumpApp(
          tester,
          Builder(
            builder: (context) => GestureDetector(
              onTap: () => Navigator.of(context).push<void>(
                PageRouteBuilder<void>(pageBuilder: (_, _, _) => WeekReviewScreen(week: week)),
              ),
              child: const Scaffold(body: Text('open')),
            ),
          ),
          services: services,
        );
        await tester.tap(find.text('open'));
        await settle(tester);

        for (var step = 0; step < ReviewStep.values.length - 1; step++) {
          if (ReviewStep.values[step] == ReviewStep.reflection) {
            await tester.enterText(find.byType(EditableText), 'A steady week');
            await tester.pump(const Duration(seconds: 1));
          }
          expect(tester.takeException(), isNull, reason: '${ReviewStep.values[step]}');
          await tester.tap(find.text(w['next']!));
          await settle(tester);
        }
        // Back returns one step, with the words still there.
        await tester.tap(find.text(w['back']!));
        await settle(tester);
        expect(find.text('A steady week'), findsOneWidget);
        await tester.tap(find.text(w['next']!));
        await settle(tester);

        await tester.tap(find.text(w['finish']!));
        await settle(tester);
        expect(find.byType(WeekReviewScreen), findsNothing);
        final review = (await tester.runAsync(() => services.weekReviews.of(week)))!;
        expect(review.reflection, 'A steady week');
        expect(review.finishedAt, isNotNull);
        expect(review.isOpen, isFalse);
      });

      testWidgets('Today offers the review on a Sunday until it is put aside', (tester) async {
        final services = await seededServices(tester, language: language);
        await pumpApp(tester, const TodayScreen(), services: services);
        await settle(tester);
        expect(find.byType(WeekReviewTile), findsOneWidget);
        expect(find.text(w['start']!), findsOneWidget);

        // Settling would let the toast run out, so only a few frames.
        Future<void> shortly() async {
          for (var i = 0; i < 6; i++) {
            await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        await tester.tap(find.bySemanticsLabel(w['dismiss']!));
        await shortly();
        expect(find.text(w['start']!), findsNothing);

        await tester.tap(find.text(w['undo']!));
        await settle(tester);
        expect(find.text(w['start']!), findsOneWidget);

        await tester.tap(find.text(w['start']!));
        await settle(tester);
        expect(find.byType(WeekReviewScreen), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('Today offers no review later in the week', (tester) async {
        final services = await seededServices(
          tester,
          language: language,
          now: DateTime(2026, 12, 28, 10),
        );
        await pumpApp(tester, const TodayScreen(), services: services);
        await settle(tester);
        expect(find.text(w['start']!), findsNothing);
        await tester.pumpWidget(const SizedBox());
      });
    });
  }
}
