import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/models.dart';
import '../../domain/notes/note.dart';
import '../../domain/notes/text_folding.dart';
import '../../domain/tasks/tasks.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import '../planning/date_sheet.dart';
import '../planning/planning_text.dart';
import '../trackers/library/tracker_row.dart' show actionIcon;
import 'logic/note_actions.dart';

/// Opens what [note] can be linked to: a day, an open task, a tracker. What it
/// is linked to already carries a mark, and a tap takes the link away.
Future<void> showLinkSheet(NoteActions actions, Note note, {VoidCallback? onDone}) async {
  final context = actions.context;
  final app = AppScope.of(context);
  final tasks = await app.repositories.tasks.tasks.watchAll().first;
  final trackers = await app.repositories.trackers.watchActive().first;
  if (!context.mounted) return;
  final l10n = context.l10n;
  await showAppSheet<void>(
    context,
    title: l10n.notesLink,
    barrierLabel: l10n.actionClose,
    detents: const <SheetDetent>{SheetDetent.half, SheetDetent.full},
    builder: (_) => _LinkBody(
      actions: actions,
      note: note,
      tasks: <Task>[
        for (final task in tasks)
          if (task.isOpen || note.links.contains(NoteLink.task(task.id))) task,
      ],
      trackers: trackers,
      onDone: onDone,
    ),
  );
}

class _LinkBody extends StatefulWidget {
  const _LinkBody({
    required this.actions,
    required this.note,
    required this.tasks,
    required this.trackers,
    required this.onDone,
  });

  final NoteActions actions;
  final Note note;
  final List<Task> tasks;
  final List<Tracker> trackers;
  final VoidCallback? onDone;

  @override
  State<_LinkBody> createState() => _LinkBodyState();
}

class _LinkBodyState extends State<_LinkBody> {
  /// How many tasks and trackers show before a search.
  static const int _most = 8;

  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _toggle(NoteLink link) {
    AppSheetController.of(context).close();
    final has = widget.note.links.contains(link);
    unawaited(
      widget.actions.link(
        widget.note,
        add: <NoteLink>[if (!has) link],
        remove: <NoteLink>[if (has) link],
      ),
    );
    widget.onDone?.call();
  }

  Future<void> _chooseDay() async {
    final context = widget.actions.context;
    final day = widget.note.links.map((link) => link.day).nonNulls.firstOrNull;
    final choice = await showDateSheet(
      context,
      title: context.l10n.notesLinkDay,
      value: TaskDate(day ?? AppScope.of(context).today),
      allowsTime: false,
      allowsNone: false,
    );
    final date = choice?.date?.date;
    if (date == null) return;
    await widget.actions.link(
      widget.note,
      add: <NoteLink>[NoteLink.day(date)],
      remove: <NoteLink>[if (day != null && day != date) NoteLink.day(day)],
    );
    widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final words = TextFolding.fold(_query.text).trim();
    bool fits(String name) => words.isEmpty || TextFolding.fold(name).contains(words);
    final links = widget.note.links;
    List<T> chosenFirst<T>(Iterable<T> all, NoteLink Function(T item) linkOf) {
      final list = all.toList();
      return <T>[
        ...list.where((item) => links.contains(linkOf(item))),
        ...list.where((item) => !links.contains(linkOf(item))),
      ].take(_most).toList();
    }

    final tasks = chosenFirst(
      widget.tasks.where((task) => fits(task.title)),
      (task) => NoteLink.task(task.id),
    );
    final trackers = chosenFirst(
      widget.trackers.where((tracker) => fits(tracker.name)),
      (tracker) => NoteLink.tracker(tracker.id),
    );
    final day = links.map((link) => link.day).nonNulls.firstOrNull;
    Widget row(NoteLink link, Widget leading, String title) => GroupedRow(
      key: ValueKey<String>(link.target),
      leading: leading,
      title: title,
      trailing: SizedBox.square(
        dimension: 20,
        child: links.contains(link) ? const Center(child: GlyphIcon(Glyph.check, size: 13)) : null,
      ),
      onPressed: () => _toggle(link),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (widget.tasks.length + widget.trackers.length > _most) ...<Widget>[
          TextFieldWell(
            controller: _query,
            semanticLabel: l10n.notesLinkSearch,
            hint: l10n.notesLinkSearch,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        GroupedList(
          children: <Widget>[
            GroupedRow(
              leading: actionIcon(Icons.today_rounded),
              title: l10n.notesLinkDay,
              value: day == null ? null : PlanningText.of(context).day(day),
              showChevron: true,
              onPressed: () => unawaited(_chooseDay()),
            ),
            if (day != null)
              GroupedRow(
                leading: actionIcon(Icons.link_off_rounded),
                title: l10n.notesUnlinkDay,
                onPressed: () => _toggle(NoteLink.day(day)),
              ),
          ],
        ),
        if (tasks.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          GroupedList(
            header: l10n.libraryTasks,
            children: <Widget>[
              for (final task in tasks)
                row(
                  NoteLink.task(task.id),
                  actionIcon(
                    task.isOpen ? Icons.radio_button_unchecked : Icons.check_circle_rounded,
                  ),
                  task.title,
                ),
            ],
          ),
        ],
        if (trackers.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          GroupedList(
            header: l10n.tabTrackers,
            children: <Widget>[
              for (final tracker in trackers)
                row(
                  NoteLink.tracker(tracker.id),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: ColorDot(color: Color(tracker.color)),
                  ),
                  tracker.name,
                ),
            ],
          ),
        ],
        if (tasks.isEmpty && trackers.isEmpty && words.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.lg),
            child: Text(l10n.notesLinkNothing, style: AppText.body),
          ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}
