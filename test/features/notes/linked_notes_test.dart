import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/features/analytics/tracker_detail_screen.dart';
import 'package:disciline/features/notes/editor/note_page_view.dart';
import 'package:disciline/features/tasks/editor/task_editor_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);

    testWidgets('[$language] a task and a tracker list the notes linked to them', (tester) async {
      final harness = await openHarness(tester, language);
      final task = await addTask(tester, harness, 'Essay', day: 10);
      await db(tester, () => harness.addTracker(type: FieldType.duration));
      final note = await addNote(
        tester,
        harness,
        title: 'Sources',
        edit: (note) =>
            note.copyWith(links: <NoteLink>[NoteLink.task(task.id), const NoteLink.tracker('t')]),
      );
      await addNote(tester, harness, title: 'Elsewhere');

      for (final (type, page) in <(Type, Widget)>[
        (TaskEditorScreen, TaskEditorScreen(taskId: task.id)),
        (TrackerDetailScreen, const TrackerDetailScreen(trackerId: 't')),
      ]) {
        await pumpScreen(tester, harness, page);
        expect(find.byType(type), findsOneWidget);
        expect(find.text(l10n.notesLinkedHere), findsOneWidget);
        expect(find.text('Elsewhere'), findsNothing);
        await tapText(tester, 'Sources');
        expect(find.byType(NotePageView), findsOneWidget);
        await tester.binding.handlePopRoute();
        await settle(tester);
        await tester.pumpWidget(const SizedBox());
      }

      await db(tester, () => harness.services.notes.delete(<String>[note.id]));
      await pumpScreen(tester, harness, TaskEditorScreen(taskId: task.id));
      expect(find.text(l10n.notesLinkedHere), findsNothing);
    });
  }
}
