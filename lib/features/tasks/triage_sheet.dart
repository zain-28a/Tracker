import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../core/time/logical_day.dart';
import '../../domain/tasks/tasks.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import '../planning/month_calendar.dart';
import '../planning/planning_text.dart';
import '../trackers/editor/widgets/reveal.dart';
import 'logic/task_actions.dart';

/// Asks about every open task planned for an earlier day: do it today, put it
/// off, or drop it. A task without an answer stays where it was and is asked
/// about again; nothing moves by itself. "Done" carries out the answers as one
/// step, with one undo.
Future<void> showTriageSheet(TaskActions actions) async {
  final context = actions.context;
  final app = AppScope.of(context);
  final items = TaskTriage.pending(
    await app.repositories.tasks.tasks.all(),
    app.today,
    app.logicalDay,
  );
  if (items.isEmpty || !context.mounted) return;
  UndoToastHost.maybeOf(context)?.dismiss();
  final answers = ValueNotifier<Map<String, TriageDecision>>(const <String, TriageDecision>{});
  final l10n = context.l10n;
  await showAppSheet<void>(
    context,
    title: l10n.tasksTriageTitle,
    barrierLabel: l10n.actionClose,
    builder: (_) => _TriageBody(items: items, answers: answers),
    footer: (sheet) => ValueListenableBuilder<Map<String, TriageDecision>>(
      valueListenable: answers,
      builder: (_, chosen, _) => PrimaryButton(
        label: l10n.actionDone,
        onPressed: chosen.isEmpty
            ? null
            : () {
                AppSheetController.of(sheet).close();
                unawaited(actions.triage(chosen));
              },
      ),
    ),
  );
}

class _TriageBody extends StatefulWidget {
  const _TriageBody({required this.items, required this.answers});

  final List<TriageItem> items;
  final ValueNotifier<Map<String, TriageDecision>> answers;

  @override
  State<_TriageBody> createState() => _TriageBodyState();
}

class _TriageBodyState extends State<_TriageBody> {
  /// The task whose calendar is open.
  String? _picking;

  Map<String, TriageDecision> get _answers => widget.answers.value;

  void _answer(String id, TriageDecision? decision) => setState(() {
    widget.answers.value = <String, TriageDecision>{..._answers, id: ?decision}
      ..removeWhere((key, _) => key == id && decision == null);
    _picking = null;
  });

  void _allToday() => setState(() {
    widget.answers.value = <String, TriageDecision>{
      for (final item in widget.items) item.task.id: const TriageToday(),
    };
    _picking = null;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(l10n.tasksTriageNote, style: AppText.body),
        if (widget.items.length > 1)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppChip(label: l10n.tasksTriageAllToday, onPressed: _allToday),
          ),
        const SizedBox(height: AppSpacing.sm),
        for (final item in widget.items) ...<Widget>[
          _item(context, item),
          const SizedBox(height: AppSpacing.tileGap),
        ],
      ],
    );
  }

  Widget _item(BuildContext context, TriageItem item) {
    final l10n = context.l10n;
    final text = PlanningText.of(context);
    final id = item.task.id;
    final answer = _answers[id];
    final tomorrow = text.today.next;
    final other = answer is TriagePostpone && answer.to != tomorrow ? answer.to : null;
    void toggle(TriageDecision decision, {required bool chosen}) =>
        _answer(id, chosen ? null : decision);
    return DepthTile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(item.task.title, style: AppText.rowTitle),
          Text(
            <String>[
              l10n.tasksPlannedFor(text.day(item.plannedFor, inSentence: true)),
              if (item.task.postponementCount > 0) l10n.tasksPostponed(item.task.postponementCount),
            ].join(' · '),
            style: AppText.meta,
          ),
          Wrap(
            spacing: AppSpacing.sm,
            children: <Widget>[
              AppChip(
                label: l10n.planningToday,
                selected: answer is TriageToday,
                onPressed: () => toggle(const TriageToday(), chosen: answer is TriageToday),
              ),
              AppChip(
                label: l10n.planningTomorrow,
                selected: answer is TriagePostpone && other == null,
                onPressed: () => toggle(
                  TriagePostpone(tomorrow),
                  chosen: answer is TriagePostpone && other == null,
                ),
              ),
              AppChip(
                label: other == null ? l10n.tasksTriageOther : text.day(other),
                selected: other != null,
                onPressed: () => setState(() => _picking = _picking == id ? null : id),
              ),
              AppChip(
                label: l10n.actionDelete,
                selected: answer is TriageDelete,
                onPressed: () => toggle(const TriageDelete(), chosen: answer is TriageDelete),
              ),
            ],
          ),
          Reveal(
            child: _picking != id
                ? null
                : MonthCalendar(
                    value: other,
                    first: tomorrow,
                    onChanged: (LogicalDate day) => _answer(id, TriagePostpone(day)),
                  ),
          ),
        ],
      ),
    );
  }
}
