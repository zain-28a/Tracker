import 'dart:async';

import 'package:flutter/services.dart' show TextCapitalization, TextInputAction;
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_block.dart';
import '../../../domain/notes/note_document.dart';
import '../../../domain/notes/styled_text.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/ink/ink.dart';
import '../../entry/entry_text.dart';
import '../editor/tool_icons.dart';
import '../library/note_tile.dart';
import '../open_note.dart';

/// The quick note on Today: a line that becomes a note at once, a way to the
/// pen, and the note edited last.
class QuickNoteTile extends StatefulWidget {
  /// Creates the tile.
  const QuickNoteTile({super.key});

  @override
  State<QuickNoteTile> createState() => _QuickNoteTileState();
}

class _QuickNoteTileState extends State<QuickNoteTile> {
  late final AppServices _app = AppScope.of(context);
  late final StreamSubscription<List<Note>> _subscription;
  final TextEditingController _text = TextEditingController();
  Note? _last;
  bool _isEmpty = true;

  @override
  void initState() {
    super.initState();
    _subscription = _app.notes.watch().listen((notes) {
      // Pinned notes come first in the list; here the hand's latest counts.
      Note? last;
      for (final note in notes) {
        if (last == null || note.editedAt.isAfter(last.editedAt)) last = note;
      }
      setState(() => _last = last);
    });
    _text.addListener(() {
      final isEmpty = _text.text.trim().isEmpty;
      if (isEmpty != _isEmpty) setState(() => _isEmpty = isEmpty);
    });
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n;
    final service = _app.notes;
    _text.clear();
    final note = await service.save(
      service.draft().copyWith(
        document: NoteDocument(<NoteBlock>[TextBlock(_app.ids.newId(), text: StyledText(text))]),
      ),
    );
    _app.feedback.play(FeedbackToken.success);
    toasts.show(
      UndoToastData(
        message: l10n.notesQuickSaved(EntryText.isolate(note.heading)),
        undoLabel: l10n.actionUndo,
        onUndo: () => unawaited(service.delete(<String>[note.id])),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final last = _last;
    return DepthTile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 2, bottom: AppSpacing.sm),
            child: Semantics(header: true, child: Text(l10n.notesQuick, style: AppText.tileTitle)),
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: TextFieldWell(
                  controller: _text,
                  semanticLabel: l10n.notesQuick,
                  hint: l10n.notesTextHint,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => unawaited(_save()),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              // The pen makes way for the tick once there is something to keep.
              if (_isEmpty)
                IconCircleButton(
                  icon: const ToolIcon(InkTool.pen, size: 20),
                  semanticLabel: l10n.notesNewDrawing,
                  onPressed: () => unawaited(createNote(context, draws: true)),
                )
              else
                IconCircleButton(
                  tone: CircleTone.white,
                  icon: const GlyphIcon(Glyph.check, size: 14, color: AppColors.onWhite),
                  semanticLabel: l10n.actionSave,
                  onPressed: () => unawaited(_save()),
                ),
            ],
          ),
          if (last != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            LinkedNoteRow(
              note: last,
              isLast: true,
              onOpen: (place) => unawaited(openNote(context, last, from: place)),
            ),
          ],
        ],
      ),
    );
  }
}
