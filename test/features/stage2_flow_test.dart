// The main way through stage 2, over the whole app: what is changed in one
// place shows the same everywhere at once.

import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/features/notes/library/notes_section.dart';
import 'package:disciline/features/notes/today/quick_note_tile.dart';
import 'package:disciline/features/shell/app_shell.dart';
import 'package:disciline/features/tasks/tasks_screen.dart';
import 'package:disciline/features/timeline/widgets/agenda_list.dart';
import 'package:disciline/features/timeline/widgets/item_card.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:disciline/ui/timeline/timeline.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shell/shell_harness.dart';
import 'tasks/support.dart';

void main() {
  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);
    final arabic = language == 'ar';

    testWidgets('[$language] a task from the add sheet to the timeline to the library', (
      tester,
    ) async {
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, const AppShell());
      Finder within(Type screen, String text) =>
          find.descendant(of: find.byType(screen), matching: find.text(text));
      Future<void> open(String tab) async {
        await tester.tap(tabNamed(tab));
        await settle(tester);
      }

      // Written in the add sheet, it is in today's plan.
      final title = arabic ? 'مراجعة' : 'Review';
      await tapLabel(tester, l10n.actionAdd);
      await tester.enterText(
        find.byType(EditableText).last,
        arabic ? 'مراجعة اليوم الساعة 5 مساءً لمدة ساعة' : 'Review today 5pm for 1h',
      );
      await settle(tester);
      await tapText(tester, l10n.actionAdd);
      expect(within(TodayScreen, title), findsOneWidget);

      // Finished on the timeline, it is finished on Today and in the library.
      await open(l10n.shellTabTimeline);
      await tester.tap(within(AgendaList, title));
      await settle(tester);
      expect(
        tester.widget<TimelineView>(find.byType(TimelineView)).controller!.selectedId,
        isNotNull,
      );
      await tester.tap(within(ItemCard, l10n.tasksComplete));
      await settle(tester);
      expect(within(ItemCard, l10n.tasksReopen), findsOneWidget);
      final task = await readTask(tester, harness, title);
      expect(task.isDone, isTrue);
      expect(task.estimate, const Duration(hours: 1));

      // The undo reaches every place too.
      await undo(tester, language);
      expect(within(ItemCard, l10n.tasksComplete), findsOneWidget);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await settle(tester);

      await open(l10n.shellTabLibrary);
      await tapLabel(tester, l10n.libraryTasks);
      expect(within(TasksScreen, title), findsOneWidget);
      await db(tester, () => harness.services.tasks.tasks.planFor(<String>[task.id], dec(12)));
      await settle(tester);
      expect(within(TasksScreen, l10n.tasksBucketSoon), findsOneWidget);
      await open(l10n.tabToday);
      expect(within(TodayScreen, title), findsNothing);

      // A quick note is in the library at once.
      final quick = find.descendant(
        of: find.byType(QuickNoteTile),
        matching: find.byType(EditableText),
      );
      await tester.ensureVisible(quick);
      await tester.enterText(quick, 'Lemons');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      await open(l10n.shellTabLibrary);
      await tapLabel(tester, l10n.libraryNotes);
      expect(within(NotesSection, 'Lemons'), findsWidgets);
    });
  }
}
