import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/settings/note_settings.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/sheets/app_sheet.dart';
import '../../trackers/library/tracker_row.dart' show actionIcon;
import '../logic/note_library_controller.dart';
import 'folder_sheets.dart';

/// Opens how the notes are shown: as sheets or rows, in which order, and which
/// of them. [context] is that of the screen; the notes behind the sheet follow
/// every choice at once.
Future<void> showNoteView(BuildContext context, NoteLibraryController library) {
  UndoToastHost.maybeOf(context)?.dismiss();
  final l10n = context.l10n;
  return showAppSheet<void>(
    context,
    title: l10n.notesView,
    barrierLabel: l10n.actionClose,
    builder: (sheet) => ListenableBuilder(
      listenable: library,
      builder: (_, _) {
        void show(NoteShelf shelf) {
          AppSheetController.of(sheet).close();
          library.shelf = shelf;
        }

        String sortName(NoteSort sort) => switch (sort) {
          NoteSort.edited => l10n.notesSortEdited,
          NoteSort.created => l10n.notesSortCreated,
          NoteSort.title => l10n.notesSortTitle,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SegmentedControl<bool>(
              segments: <Segment<bool>>[
                Segment<bool>(value: false, label: l10n.notesViewSheets),
                Segment<bool>(value: true, label: l10n.notesViewRows),
              ],
              selected: library.asList,
              onChanged: (asList) => library.setLook(asList: asList),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.notesSort, style: AppText.caption),
            const SizedBox(height: AppSpacing.sm),
            SegmentedControl<NoteSort>(
              segments: <Segment<NoteSort>>[
                for (final sort in NoteSort.values)
                  Segment<NoteSort>(value: sort, label: sortName(sort)),
              ],
              selected: library.sort,
              onChanged: (sort) => library.setLook(sort: sort),
            ),
            const SizedBox(height: AppSpacing.lg),
            GroupedList(
              children: <Widget>[
                GroupedRow(
                  leading: actionIcon(Icons.folder_outlined),
                  title: l10n.notesFolders,
                  showChevron: true,
                  onPressed: () => showNoteFolders(context),
                ),
                if (library.shelf == NoteShelf.notes && library.notes.isNotEmpty)
                  GroupedRow(
                    leading: actionIcon(Icons.checklist_rounded),
                    title: l10n.notesSelectSeveral,
                    onPressed: () {
                      AppSheetController.of(sheet).close();
                      library.beginSelection();
                    },
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            GroupedList(
              children: <Widget>[
                if (library.shelf != NoteShelf.notes)
                  GroupedRow(
                    leading: actionIcon(Icons.sticky_note_2_outlined),
                    title: l10n.libraryNotes,
                    onPressed: () => show(NoteShelf.notes),
                  ),
                if (library.shelf != NoteShelf.archive)
                  GroupedRow(
                    leading: actionIcon(Icons.archive_outlined),
                    title: l10n.notesShelfArchive,
                    value: _count(library, NoteShelf.archive),
                    onPressed: () => show(NoteShelf.archive),
                  ),
                if (library.shelf != NoteShelf.deleted)
                  GroupedRow(
                    leading: actionIcon(Icons.delete_outline_rounded),
                    title: l10n.notesShelfDeleted,
                    value: _count(library, NoteShelf.deleted),
                    onPressed: () => show(NoteShelf.deleted),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

String? _count(NoteLibraryController library, NoteShelf shelf) {
  final count = library.countOn(shelf);
  return count == 0 ? null : '$count';
}
