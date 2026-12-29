import 'package:disciline/app/app.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/intro/first_launch.dart';
import 'package:disciline/features/intro/intro_screen.dart';
import 'package:disciline/features/shell/app_shell.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'today/today_harness.dart';

void main() {
  for (final language in <String>['en', 'ar']) {
    testWidgets('the introduction is walked through once ($language)', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final l10n = stringsOf(language);
      final harness = await openHarness(tester, language);
      expect(await tester.runAsync(() => needsIntro(harness.services)), isTrue);
      await tester.pumpWidget(DiscilineApp(services: harness.services, showIntro: true));
      await settle(tester);
      expect(find.text(l10n.introDayTitle), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);

      // Swiped from right to left in both languages.
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await settle(tester);
      expect(find.text(l10n.introTrackTitle), findsOneWidget);
      // Back turns a page back.
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text(l10n.introDayTitle), findsOneWidget);
      await tester.tap(find.text(l10n.introNext));
      await settle(tester);
      await tester.tap(find.text(l10n.introNext));
      await settle(tester);
      await tester.tap(find.text(l10n.introStart));
      await settle(tester);
      expect(find.byType(IntroScreen), findsNothing);
      expect(find.byType(AppShell), findsOneWidget);
      expect(harness.services.settings.value.introSeen, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('someone with data never sees it', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addNamed(
      tester,
      harness,
      'Read',
      const FieldDefinition(id: 'f', name: 'Done', type: FieldType.yesNo),
    );
    expect(await tester.runAsync(() => needsIntro(harness.services)), isFalse);
    expect(harness.services.settings.value.introSeen, isTrue);
  });
}
