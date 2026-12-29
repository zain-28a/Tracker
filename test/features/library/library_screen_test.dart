import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/features/library/library_screen.dart';
import 'package:disciline/features/library/section_bar.dart';
import 'package:disciline/features/notes/library/notes_section.dart';
import 'package:disciline/features/tasks/tasks_screen.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:disciline/features/trackers/trackers_screen.dart';
import 'package:disciline/ui/controls/lens_bubble.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shell/shell_harness.dart';
import '../tasks/support.dart';

void main() {
  double left(WidgetTester tester, Type screen) =>
      tester.getTopLeft(find.byType(screen, skipOffstage: false)).dx;
  LensBubble bubble(WidgetTester tester) => tester.widget(find.byType(LensBubble));

  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);

    Future<DataHarness> open(WidgetTester tester) async {
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, shell);
      await tester.tap(tabNamed(l10n.shellTabLibrary));
      await settle(tester);
      return harness;
    }

    testWidgets('[$language] the slab names the parts left to right, under the top bar', (
      tester,
    ) async {
      await open(tester);
      final slab = tester.getRect(find.byType(SectionBar));
      expect(slab.top, greaterThanOrEqualTo(tester.getRect(find.byType(GlassTopBar)).bottom));
      final xs = <double>[
        for (final name in <String>[l10n.tabTrackers, l10n.libraryTasks, l10n.libraryNotes])
          tester
              .getCenter(
                find.descendant(of: find.byType(SectionBar), matching: find.bySemanticsLabel(name)),
              )
              .dx,
      ];
      expect(xs, <double>[...xs]..sort());
    });

    testWidgets('[$language] the content goes with the bubble under the finger', (tester) async {
      final harness = await open(tester);
      final slot = (tester.getSize(find.byType(SectionBar)).width - 8) / 3;
      final start = tester.getRect(find.byType(SectionBar)).centerLeft + Offset(slot / 2, 0);
      final finger = await tester.startGesture(start);
      await finger.moveBy(const Offset(30, 0));
      await finger.moveBy(Offset(slot * 0.4, 0));
      await tester.pump();
      final at = bubble(tester).position;
      expect(at, inExclusiveRange(0.35, 0.75));
      expect(left(tester, TrackersScreen), closeTo(-at * 404, 0.5));
      expect(left(tester, TasksScreen), closeTo((1 - at) * 404, 0.5));

      // On over the second to the third.
      await finger.moveBy(Offset(slot * 0.5, 0));
      await finger.moveBy(Offset(slot * 0.7, 0));
      await tester.pump();
      await finger.up();
      await settle(tester);
      expect(bubble(tester).position, 2);
      expect(find.byType(NotesSection), findsOneWidget);
      expect(find.byType(TasksScreen), findsNothing);
      expect(
        playedBy(harness).where((token) => token == FeedbackToken.selection),
        hasLength(greaterThanOrEqualTo(3)),
        reason: 'the tab, and one for each name on the way',
      );

      // A tap goes back past the one between.
      await tapLabel(tester, l10n.tabTrackers);
      expect(find.byType(TrackersScreen), findsOneWidget);
      expect(left(tester, TrackersScreen), 0);
    });

    testWidgets('[$language] a swipe on the content turns the tab, not the part', (tester) async {
      await open(tester);
      await tester.flingFrom(const Offset(195, 600), const Offset(200, 0), 1200);
      await settle(tester);
      expect(find.byType(LibraryScreen), findsNothing);
      expect(find.byType(TodayScreen), findsNothing);
      await tester.tap(tabNamed(l10n.shellTabLibrary));
      await settle(tester);
      expect(find.byType(TrackersScreen), findsOneWidget);
    });
  }

  test('the bubble is longer and flatter the faster it goes, about its place', () {
    const row = Size(300, 40);
    final still = LensBubble.outline(row, position: 1, speed: 0, count: 3);
    expect(still, const Rect.fromLTWH(100, 0, 100, 40));
    var last = still;
    for (final speed in <double>[2, 4, 7]) {
      final next = LensBubble.outline(row, position: 1, speed: -speed, count: 3);
      expect(next.width, greaterThan(last.width));
      expect(next.height, lessThan(last.height));
      expect(next.center, still.center);
      last = next;
    }
    expect(LensBubble.outline(row, position: 1, speed: 90, count: 3), last);
  });
}
