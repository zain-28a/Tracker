import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shell/shell_harness.dart';
import 'today/today_harness.dart';

void main() {
  for (final language in <String>['en', 'ar']) {
    testWidgets('days in a row are celebrated once a day ($language)', (tester) async {
      final l10n = stringsOf(language);
      final harness = await openHarness(tester, language);
      final tracker = await addNamed(
        tester,
        harness,
        'Read',
        const FieldDefinition(id: 'f', name: 'Done', type: FieldType.yesNo),
      );
      final entries = harness.services.entryService;
      final today = harness.services.today;
      Future<void> log(LogicalDate day) async {
        await tester.runAsync(
          () => entries.log(trackerId: tracker.id, day: day, values: const {'f': YesNoValue(true)}),
        );
      }

      await log(today.addDays(-1));
      await pumpScreen(tester, harness, shell);
      final card = find.bySemanticsLabel(l10n.streakAnnounce('Read', 2));
      expect(card, findsNothing);

      await log(today);
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pump(const Duration(milliseconds: 600));
      expect(card, findsOneWidget);
      expect(playedBy(harness), contains(FeedbackToken.milestone));
      expect(harness.services.settings.value.celebratedStreaks, {tracker.id: today.key});

      // It leaves by itself.
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
      expect(card, findsNothing);

      // Undone and done again the same day: not a second time.
      final logged = await tester.runAsync(
        () => harness.services.repositories.entries.watchDay(today).first,
      );
      await tester.runAsync(() => entries.delete(logged!.single.id));
      await settle(tester);
      await log(today);
      await settle(tester);
      expect(card, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
