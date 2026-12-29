import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../domain/notes/note.dart';
import '../../ui/controls/controls.dart';
import 'library/note_tile.dart';
import 'open_note.dart';

/// The notes linked to a task or a tracker, on the page of that thing: the
/// other end of the link that a note shows below its title. It takes no room
/// while there is none.
class LinkedNotes extends StatefulWidget {
  /// Lists the notes that carry [link].
  const LinkedNotes({super.key, required this.link});

  /// The thing they are linked to.
  final NoteLink link;

  @override
  State<LinkedNotes> createState() => _LinkedNotesState();
}

class _LinkedNotesState extends State<LinkedNotes> {
  static const int _page = 5;

  late final StreamSubscription<List<Note>> _subscription;
  List<Note> _notes = const <Note>[];
  int _shown = _page;

  @override
  void initState() {
    super.initState();
    // Archived ones too: putting a note away does not undo its link.
    _subscription = AppScope.of(context).repositories.notes.watchAll().listen(
      (all) => setState(
        () => _notes = <Note>[
          for (final note in all)
            if (note.links.contains(widget.link)) note,
        ],
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _notes.isEmpty
      ? const SizedBox(width: double.infinity)
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            GroupedList(
              header: context.l10n.notesLinkedHere,
              children: <Widget>[
                for (final note in _notes.take(_shown))
                  LinkedNoteRow(
                    key: ValueKey<String>(note.id),
                    note: note,
                    onOpen: (place) => unawaited(openNote(context, note, from: place)),
                  ),
              ],
            ),
            if (_notes.length > _shown)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: GhostButton(
                  label: context.l10n.settingsDeletedMore,
                  onPressed: () => setState(() => _shown += _page * 4),
                ),
              ),
          ],
        );
}
