import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/models.dart';
import '../../domain/tasks/tasks.dart';
import '../../ui/controls/controls.dart';
import '../analytics/logic/analytics_text.dart';
import '../analytics/widgets/entry_list.dart';
import '../planning/planning_text.dart';
import '../tasks/editor/task_editor_screen.dart';
import 'logic/insights_controller.dart';
import 'widgets/insight_page.dart';

/// Opens the records some figure or sentence rests on: the entries of
/// [trackerIds] on [days], and the tasks with [taskIds]. No tracker means all
/// of them.
void openRecordsBehind(
  BuildContext context, {
  required String title,
  String? note,
  Iterable<String> trackerIds = const <String>[],
  Iterable<LogicalDate> days = const <LogicalDate>[],
  Iterable<String> taskIds = const <String>[],
}) => pushPage<void>(
  Navigator.of(context),
  (_) => RecordsBehindScreen(
    title: title,
    note: note,
    trackerIds: trackerIds.toSet(),
    days: days.toSet(),
    taskIds: taskIds.toSet(),
  ),
);

/// The page of [openRecordsBehind]. Its rows open for editing, and it follows
/// the change.
class RecordsBehindScreen extends StatefulWidget {
  /// Creates the page.
  const RecordsBehindScreen({
    super.key,
    required this.title,
    this.note,
    this.trackerIds = const <String>{},
    this.days = const <LogicalDate>{},
    this.taskIds = const <String>{},
  });

  /// What the records are of.
  final String title;

  /// The sentence they stand behind, if any.
  final String? note;

  /// The trackers, or none for all of them.
  final Set<String> trackerIds;

  /// The days.
  final Set<LogicalDate> days;

  /// The tasks.
  final Set<String> taskIds;

  @override
  State<RecordsBehindScreen> createState() => _RecordsBehindScreenState();
}

class _RecordsBehindScreenState extends State<RecordsBehindScreen> {
  late final InsightsController _controller = InsightsController(AppScope.of(context));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final data = _controller.data;
      return InsightPage(
        title: widget.title,
        main: <Widget>[
          if (widget.note case final note?) InsightNote(note),
          if (data != null) ..._records(context, data),
        ],
      );
    },
  );

  List<Widget> _records(BuildContext context, InsightsData data) {
    final entries = <Tracker, List<Entry>>{
      for (final history in data.histories)
        if (widget.trackerIds.isEmpty || widget.trackerIds.contains(history.id))
          if (<Entry>[
                for (final entry in history.entries)
                  if (widget.days.contains(entry.day)) entry,
              ]
              case final own when own.isNotEmpty)
            history.tracker: own..sort((a, b) => b.day.compareTo(a.day)),
    };
    final tasks = <Task>[
      for (final task in data.tasks)
        if (widget.taskIds.contains(task.id)) task,
    ];
    if (entries.isEmpty && tasks.isEmpty) {
      return <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text(context.l10n.analyticsNoEntriesHere, style: AppText.body),
        ),
      ];
    }
    return <Widget>[
      if (tasks.isNotEmpty) BehindTasks(tasks: tasks),
      for (final MapEntry(key: tracker, value: own) in entries.entries) ...<Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.sm, AppSpacing.xs, 0),
          child: Row(
            children: <Widget>[
              ColorDot(color: Color(tracker.color)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(tracker.name, style: AppText.tileTitle)),
            ],
          ),
        ),
        EntryList(tracker: tracker, entries: own, today: data.today),
      ],
    ];
  }
}

/// Tasks as plain rows that open: the title, when it was planned, and when it
/// was finished.
class BehindTasks extends StatelessWidget {
  /// Creates the list.
  const BehindTasks({super.key, required this.tasks, this.header, this.valueOf});

  /// The tasks.
  final List<Task> tasks;

  /// A title over them.
  final String? header;

  /// A figure at the end of a row.
  final String? Function(Task task)? valueOf;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = PlanningText.of(context);
    final dates = AnalyticsText.of(context);
    final today = AppScope.of(context).today;
    return GroupedList(
      header: header,
      children: <Widget>[
        for (final task in tasks)
          GroupedRow(
            key: ValueKey<String>(task.id),
            title: task.title,
            subtitle: <String>[
              if (task.completion case final completion?)
                l10n.insightsTaskDone(dates.day(completion.day, today: today))
              else if (task.deadline case final deadline?)
                l10n.insightsTaskDue(text.taskDate(deadline))
              else if (task.workDate case final work?)
                l10n.tasksPlannedFor(text.taskDate(work, inSentence: true)),
              if (task.postponementCount > 0) l10n.tasksPostponed(task.postponementCount),
            ].join(l10n.analyticsListSeparator),
            value: valueOf?.call(task),
            showChevron: true,
            onPressed: () =>
                pushPage<void>(Navigator.of(context), (_) => TaskEditorScreen(taskId: task.id)),
          ),
      ],
    );
  }
}
