import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../app/push_page.dart';
import '../../../core/direction.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/models.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_folder.dart';
import '../../../domain/tasks/tasks.dart';
import '../../analytics/tracker_detail_screen.dart';
import '../../tasks/editor/task_editor_screen.dart';
import '../logic/note_editor_controller.dart';
import '../logic/note_text.dart';
import '../paper/paper_look.dart';

/// Below the title: when the note was edited, its folder and tags, and what it
/// is linked to, as far as that still exists.
class NoteFacts extends StatefulWidget {
  /// Creates the lines for the open [note].
  const NoteFacts({super.key, required this.note, required this.margin});

  /// The open note.
  final NoteEditorController note;

  /// The space at both sides.
  final double margin;

  @override
  State<NoteFacts> createState() => _NoteFactsState();
}

class _NoteFactsState extends State<NoteFacts> {
  late final List<StreamSubscription<void>> _subscriptions;
  List<NoteFolder> _folders = const <NoteFolder>[];
  List<Task> _tasks = const <Task>[];
  List<Tracker> _trackers = const <Tracker>[];

  @override
  void initState() {
    super.initState();
    final repositories = AppScope.of(context).repositories;
    _subscriptions = <StreamSubscription<void>>[
      repositories.noteFolders.watchAll().listen((all) => setState(() => _folders = all)),
      repositories.tasks.tasks.watchAll().listen((all) => setState(() => _tasks = all)),
      repositories.trackers.watchAll().listen((all) => setState(() => _trackers = all)),
    ];
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }

  void _open(Widget screen) => unawaited(pushPage<void>(Navigator.of(context), (_) => screen));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.note,
    builder: (context, _) {
      final note = widget.note.note;
      final look = PaperLook.of(widget.note.page);
      final text = NoteText.of(context);
      final folder = _folders.where((folder) => folder.id == note.folderId).firstOrNull;
      final facts = <String>[
        text.when(note.editedAt),
        ?folder?.name,
        for (final tag in note.tags) '#$tag',
      ].map((fact) => '\u2068$fact\u2069').join('  ·  ');
      final chips = <Widget>[
        for (final link in note.links)
          ?switch (link.kind) {
            NoteLinkKind.day => _Chip(
              look: look,
              icon: Icons.today_rounded,
              label: text.planning.day(link.day!),
            ),
            NoteLinkKind.task => switch (_tasks.where((t) => t.id == link.target).firstOrNull) {
              final task? => _Chip(
                look: look,
                icon: task.isOpen ? Icons.radio_button_unchecked : Icons.check_circle_rounded,
                label: task.title,
                onPressed: () => _open(TaskEditorScreen(taskId: task.id)),
              ),
              null => null,
            },
            NoteLinkKind.tracker => switch (_trackers
                .where((t) => t.id == link.target)
                .firstOrNull) {
              final tracker? => _Chip(
                look: look,
                icon: Icons.show_chart_rounded,
                label: tracker.name,
                onPressed: () => _open(TrackerDetailScreen(trackerId: tracker.id)),
              ),
              null => null,
            },
          },
      ];
      return Directionality(
        textDirection: readingDirectionOf(context),
        child: Padding(
          padding: EdgeInsets.fromLTRB(widget.margin, 2, widget.margin, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  if (note.color case final color?)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 7),
                      child: SizedBox.square(
                        dimension: 9,
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: Color(color), shape: BoxShape.circle),
                        ),
                      ),
                    ),
                  if (note.isPinned)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 5),
                      child: Icon(Icons.push_pin, size: 12, color: look.soft),
                    ),
                  Expanded(
                    child: Text(
                      facts,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: look.soft),
                    ),
                  ),
                ],
              ),
              if (chips.isNotEmpty) Wrap(spacing: AppSpacing.sm, children: chips),
            ],
          ),
        ),
      );
    },
  );
}

/// A link on the paper: an outline, a sign and a name.
class _Chip extends StatelessWidget {
  const _Chip({required this.look, required this.icon, required this.label, this.onPressed});

  final PaperLook look;
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      height: 28,
      constraints: const BoxConstraints(maxWidth: 240),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        borderRadius: AppRadii.pillBorder,
        border: Border.all(color: look.ink.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: look.soft),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.chip.copyWith(color: look.ink),
            ),
          ),
        ],
      ),
    );
    final target = SizedBox(
      height: AppSizes.minTouch - 4,
      child: Center(widthFactor: 1, child: chip),
    );
    if (onPressed == null) return target;
    return Pressable(
      onPressed: onPressed,
      semanticLabel: label,
      excludeSemantics: true,
      borderRadius: AppRadii.pillBorder,
      child: target,
    );
  }
}
