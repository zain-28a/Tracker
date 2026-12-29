import 'package:flutter/widgets.dart';

import '../../app/push_page.dart';
import '../../domain/notes/note.dart';
import 'editor/note_editor_screen.dart';

/// Opens [note]. With [from], the place of its tile, the page grows out of
/// it and goes back into it.
Future<void> openNote(BuildContext context, Note note, {PageOrigin? from}) =>
    pushPage<void>(Navigator.of(context), (_) => NoteEditorScreen.of(note), from: from);

/// Begins a new note, in [folderId] if given. With [draws] the pen is in hand.
Future<void> createNote(BuildContext context, {String? folderId, bool draws = false}) =>
    pushPage<void>(
      Navigator.of(context),
      (_) => NoteEditorScreen.fresh(folderId: folderId, draws: draws),
    );

/// Where on the screen the widget at [context] is now, or `null` when it is
/// gone or out of sight.
Rect? placeOnScreen(BuildContext context) {
  if (!context.mounted) return null;
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) return null;
  final place = box.localToGlobal(Offset.zero) & box.size;
  final screen = Offset.zero & MediaQuery.sizeOf(Navigator.of(context).context);
  return place.overlaps(screen) ? place : null;
}
