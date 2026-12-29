import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../domain/notes/note.dart';
import '../../domain/notes/note_filter.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import '../planning/palette_row.dart';
import '../tasks/task_menu.dart' show TagEditor;
import '../trackers/library/tracker_row.dart' show actionIcon;
import 'export/note_pdf.dart';
import 'library/folder_sheets.dart';
import 'link_sheet.dart';
import 'logic/note_actions.dart';
import 'logic/note_text.dart';
import 'paper/note_image.dart';

/// Opens what can be done to [notes], one or many.
///
/// [actions] carries the context of the screen. [first] are rows of the
/// caller's own, on top. [onDone] runs once an action was taken; [onSelect]
/// begins a selection with the one note; [onRemoved] runs when the notes were
/// deleted or archived.
Future<void> showNoteMenu(
  NoteActions actions,
  List<Note> notes, {
  List<Widget> Function(BuildContext sheet)? first,
  VoidCallback? onDone,
  VoidCallback? onSelect,
  VoidCallback? onRemoved,
}) {
  final context = actions.context;
  UndoToastHost.maybeOf(context)?.dismiss();
  final l10n = context.l10n;
  return showAppSheet<void>(
    context,
    title: notes.length == 1
        ? NoteText.of(context).heading(notes.single)
        : l10n.notesSelected(notes.length),
    barrierLabel: l10n.actionClose,
    builder: (sheet) => _NoteMenu(
      actions: actions,
      notes: notes,
      first: first?.call(sheet) ?? const <Widget>[],
      onDone: onDone,
      onSelect: onSelect,
      onRemoved: onRemoved,
    ),
  );
}

class _NoteMenu extends StatelessWidget {
  const _NoteMenu({
    required this.actions,
    required this.notes,
    required this.first,
    required this.onDone,
    required this.onSelect,
    required this.onRemoved,
  });

  final NoteActions actions;
  final List<Note> notes;
  final List<Widget> first;
  final VoidCallback? onDone;
  final VoidCallback? onSelect;
  final VoidCallback? onRemoved;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final one = notes.length == 1 ? notes.single : null;
    final pinned = notes.every((note) => note.isPinned);
    final archived = notes.every((note) => note.isArchived);

    void run(Future<void> Function() action, {bool removes = false}) {
      AppSheetController.of(context).close();
      unawaited(action());
      onDone?.call();
      if (removes) onRemoved?.call();
    }

    /// The next content takes the place of this one in the same sheet.
    void next(Future<void> Function() action) => unawaited(action());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (first.isNotEmpty) ...<Widget>[
          GroupedList(children: first),
          const SizedBox(height: AppSpacing.md),
        ],
        GroupedList(
          children: <Widget>[
            GroupedRow(
              leading: actionIcon(pinned ? Icons.push_pin : Icons.push_pin_outlined),
              title: pinned ? l10n.notesUnpin : l10n.notesPin,
              onPressed: () => run(() => actions.pin(notes, pinned: !pinned)),
            ),
            if (onSelect case final select?)
              GroupedRow(
                leading: actionIcon(Icons.checklist_rounded),
                title: l10n.notesSelect,
                onPressed: () {
                  AppSheetController.of(context).close();
                  select();
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        GroupedList(
          children: <Widget>[
            GroupedRow(
              leading: actionIcon(Icons.folder_outlined),
              title: l10n.notesMoveToFolder,
              showChevron: true,
              onPressed: () => next(
                () => showNoteFolderPicker(
                  actions.context,
                  current: one?.folderId,
                  onChosen: (folder) {
                    unawaited(actions.moveTo(notes, folder));
                    onDone?.call();
                  },
                ),
              ),
            ),
            GroupedRow(
              leading: actionIcon(Icons.palette_outlined),
              title: l10n.notesColor,
              showChevron: true,
              onPressed: () => next(() => _showColors(actions, notes, onDone)),
            ),
            GroupedRow(
              leading: actionIcon(Icons.tag_rounded),
              title: l10n.notesTags,
              showChevron: true,
              onPressed: () => next(() => showNoteTags(actions, notes, onDone: onDone)),
            ),
            if (one != null)
              GroupedRow(
                leading: actionIcon(Icons.link_rounded),
                title: l10n.notesLink,
                showChevron: true,
                onPressed: () => next(() => showLinkSheet(actions, one, onDone: onDone)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        GroupedList(
          children: <Widget>[
            if (one != null)
              GroupedRow(
                leading: actionIcon(Icons.image_outlined),
                title: l10n.notesSavePicture,
                onPressed: () => run(() => saveNotePicture(actions.context, one)),
              ),
            if (one != null)
              GroupedRow(
                leading: actionIcon(Icons.picture_as_pdf_outlined),
                title: l10n.notesSavePdf,
                onPressed: () => run(() => saveNotePdf(actions.context, one)),
              ),
            GroupedRow(
              leading: actionIcon(archived ? Icons.unarchive_outlined : Icons.archive_outlined),
              title: archived ? l10n.notesUnarchive : l10n.notesArchive,
              onPressed: () =>
                  run(() => actions.archive(notes, archived: !archived), removes: !archived),
            ),
            GroupedRow(
              leading: actionIcon(Icons.delete_outline_rounded),
              title: l10n.actionDelete,
              onPressed: () => run(() => actions.delete(notes), removes: true),
            ),
          ],
        ),
      ],
    );
  }
}

Future<void> _showColors(NoteActions actions, List<Note> notes, VoidCallback? onDone) {
  final l10n = actions.context.l10n;
  final shared = notes.every((note) => note.color == notes.first.color) ? notes.first.color : null;
  return showAppSheet<void>(
    actions.context,
    title: l10n.notesColor,
    barrierLabel: l10n.actionClose,
    builder: (sheet) {
      void choose(int? color) {
        AppSheetController.of(sheet).close();
        unawaited(actions.color(notes, color));
        onDone?.call();
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          PaletteRow(
            color: shared == null ? AppColors.black : Color(shared),
            onChanged: (color) => choose(color.toARGB32()),
          ),
          const SizedBox(height: AppSpacing.md),
          GhostButton(label: l10n.notesColorNone, onPressed: () => choose(null)),
          const SizedBox(height: AppSpacing.sm),
        ],
      );
    },
  );
}

/// Opens the tags of [notes]: those they all carry are chosen. "Done" applies
/// what changed, as one step.
Future<void> showNoteTags(NoteActions actions, List<Note> notes, {VoidCallback? onDone}) async {
  final context = actions.context;
  final inUse = await AppScope.of(context).notes.watchTags().first;
  if (!context.mounted) return;
  final l10n = context.l10n;
  final before = <String>{
    for (final tag in notes.first.tags)
      if (notes.every((note) => note.hasTag(tag))) tag,
  };
  final chosen = ValueNotifier<Set<String>>(before);
  final applied = await showAppSheet<bool>(
    context,
    title: l10n.notesTags,
    barrierLabel: l10n.actionClose,
    builder: (_) => ValueListenableBuilder<Set<String>>(
      valueListenable: chosen,
      builder: (context, tags, _) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: TagEditor(
          tags: tags.toList(),
          suggestions: <String>[for (final TagCount(:tag) in inUse) tag],
          onChanged: (tags) => chosen.value = tags.toSet(),
        ),
      ),
    ),
    footer: (sheet) => PrimaryButton(
      label: l10n.actionDone,
      onPressed: () => AppSheetController.of(sheet).close(true),
    ),
  );
  if (applied != true) return;
  final add = chosen.value.difference(before), remove = before.difference(chosen.value);
  if (add.isNotEmpty || remove.isNotEmpty) await actions.tag(notes, add: add, remove: remove);
  onDone?.call();
}

/// Offers [note] as a picture to keep or to send on, through the system's own
/// dialog; the browser downloads it.
Future<void> saveNotePicture(BuildContext context, Note note) {
  final images = AppScope.of(context).noteImages, reading = readingDirectionOf(context);
  return _save(
    context,
    note,
    extension: 'png',
    mimeType: 'image/png',
    build: (_) => NoteImage.png(note, reading: reading, images: images),
  );
}

/// Offers [note] as a PDF file, in the same way.
Future<void> saveNotePdf(BuildContext context, Note note) {
  final images = AppScope.of(context).noteImages, reading = readingDirectionOf(context);
  return _save(
    context,
    note,
    extension: 'pdf',
    mimeType: 'application/pdf',
    build: (title) => NotePdf.build(note, title: title, reading: reading, images: images),
  );
}

Future<void> _save(
  BuildContext context,
  Note note, {
  required String extension,
  required String mimeType,
  required Future<Uint8List> Function(String title) build,
}) async {
  final app = AppScope.of(context), l10n = context.l10n;
  final toasts = UndoToastHost.maybeOf(context);
  final title = NoteText.of(context).heading(note);
  final name = title.replaceAll(RegExp(r'[\\/:*?"<>|\n]'), ' ').trim();
  final short = name.length > 60 ? name.substring(0, 60).trim() : name;
  try {
    final saved = await FilePicker.saveFile(
      fileName: '$short.$extension',
      bytes: await build(title),
      mimeType: mimeType,
    );
    if (saved != null) app.feedback.play(FeedbackToken.success);
  } on Exception {
    app.feedback.play(FeedbackToken.error);
    toasts?.show(
      UndoToastData(
        message: l10n.notesSaveFailed,
        undoLabel: l10n.notesTryAgain,
        onUndo: () => context.mounted
            ? unawaited(
                _save(context, note, extension: extension, mimeType: mimeType, build: build),
              )
            : null,
      ),
    );
  }
}
