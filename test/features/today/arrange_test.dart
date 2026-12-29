import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/arrange/arrange_list.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shell/shell_harness.dart';
import 'today_harness.dart';

enum _Part { one, two, three }

void main() {
  test('a layout keeps unknown names out and new sections in place', () {
    const layout = SectionLayout(order: <String>['three', 'gone', 'one'], hidden: <String>{'one'});
    expect(layout.arrange(_Part.values), <_Part>[_Part.three, _Part.one, _Part.two]);
    expect(layout.shown(_Part.values), <_Part>[_Part.three, _Part.two]);
    expect(SectionLayout.fromMap(layout.toMap()), layout);
    expect(SectionLayout.fromMap('damaged'), const SectionLayout());
    const settings = AppSettings(todayLayout: layout, introSeen: true);
    expect(AppSettings.fromMap(settings.toMap()), settings);
  });

  for (final language in <String>['en', 'ar']) {
    testWidgets('sections are hidden, shown and dragged ($language)', (tester) async {
      final l10n = stringsOf(language);
      final harness = await openHarness(tester, language);
      await addNamed(
        tester,
        harness,
        'Read',
        const FieldDefinition(id: 'f', name: 'Done', type: FieldType.yesNo),
      );
      await pumpScreen(tester, harness, shell);
      SectionLayout layout() => harness.services.settings.value.todayLayout;

      await tester.longPress(find.text('Read'), warnIfMissed: false);
      await settle(tester);
      // The row itself has no long press: the section takes it.
      expect(find.byType(ArrangeList<Enum>, skipOffstage: false), findsNothing);
      expect(find.text(l10n.arrangeTitle), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(l10n.arrangeHide(l10n.arrangeTrackers)));
      await settle(tester);
      expect(layout().hidden, <String>{'trackers'});

      // The strip is dragged below the adherence by its handle.
      final strip = find.text(l10n.arrangeDayStrip);
      final from = tester.getCenter(strip);
      final gesture = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 600));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(0, 8));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await settle(tester);
      expect(layout().order.indexOf('strip'), 1);

      // Back leaves edit mode and stays in the app.
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text(l10n.arrangeTitle), findsNothing);
      expect(find.text('Read'), findsNothing);

      await tester.ensureVisible(find.text(l10n.arrangeButton));
      await tester.tap(find.text(l10n.arrangeButton));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(l10n.arrangeShow(l10n.arrangeTrackers)));
      await tester.tap(find.text(l10n.arrangeDone));
      await settle(tester);
      expect(layout().hidden, isEmpty);
      expect(find.text('Read'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the analytics overview is arranged too', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await addNamed(
      tester,
      harness,
      'Read',
      const FieldDefinition(id: 'f', name: 'Done', type: FieldType.yesNo),
    );
    await pumpScreen(tester, harness, shell);
    await tester.tap(tabNamed(l10n.tabAnalytics));
    await settle(tester);
    final button = find.text(l10n.arrangeButton).hitTestable();
    await tester.ensureVisible(find.text(l10n.arrangeButton).last);
    await settle(tester);
    await tester.tap(button);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(l10n.arrangeHide(l10n.arrangeBreakdown)));
    await settle(tester);
    expect(harness.services.settings.value.analyticsLayout.hidden, <String>{'breakdown'});
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text(l10n.arrangeTitle), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
