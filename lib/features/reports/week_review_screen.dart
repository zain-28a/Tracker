import 'dart:async';

import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../data/reports/report_service.dart';
import '../../domain/insights/insights.dart';
import '../../domain/models/models.dart';
import '../../domain/reports/reports.dart';
import '../../domain/tasks/tasks.dart';
import '../../ui/controls/controls.dart';
import '../analytics/logic/analytics_text.dart';
import '../insights/logic/insight_text.dart';
import '../insights/logic/insights_controller.dart';
import '../insights/records_behind_screen.dart';
import '../insights/widgets/insight_page.dart';
import '../planning/date_sheet.dart';
import '../tasks/editor/task_editor_screen.dart';
import '../tasks/logic/task_actions.dart';
import '../tasks/triage_sheet.dart';
import '../trackers/editor/goal/goal_value_sheet.dart';
import '../trackers/library/tracker_summary.dart';
import 'report_words.dart';
import 'widgets/report_letter.dart';

/// The steps of a review, in order.
enum ReviewStep {
  /// The report of the week.
  report,

  /// What went well.
  wins,

  /// Tasks left over, to decide on.
  tasks,

  /// Goals, to adjust from tomorrow on.
  goals,

  /// The user's own words.
  reflection,

  /// The week ahead.
  plan,
}

/// The review of a finished week, one step at a time. Everything is kept as
/// it is done, so it can be left at any point and Back always works.
class WeekReviewScreen extends StatefulWidget {
  /// Creates the review of the week that holds [week].
  const WeekReviewScreen({super.key, required this.week, this.startsAt = ReviewStep.report});

  /// Any day of the week.
  final LogicalDate week;

  /// The step it opens on.
  final ReviewStep startsAt;

  @override
  State<WeekReviewScreen> createState() => _WeekReviewScreenState();
}

class _WeekReviewScreenState extends State<WeekReviewScreen> {
  late final AppServices _app = AppScope.of(context);
  late final InsightsController _records = InsightsController(_app);
  late final DateSpan _week = DateSpan.weekOf(widget.week);
  late ReviewStep _step = widget.startsAt;
  final TextEditingController _words = TextEditingController();
  OpenReport? _report;
  Timer? _saving;
  bool _isRead = false;

  /// What is stored of the reflection, to write only what changed.
  String _stored = '';

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    final report = await _app.reports.open(ReportKind.week, _week.first);
    final review = await _app.weekReviews.of(_week.first);
    if (!mounted) return;
    setState(() {
      _report = report;
      _stored = review?.reflection ?? '';
      _words.text = _stored;
      _isRead = true;
    });
    _words.addListener(_wrote);
  }

  void _wrote() {
    _saving?.cancel();
    _saving = Timer(const Duration(milliseconds: 600), () => unawaited(_save()));
  }

  Future<void> _save() async {
    _saving?.cancel();
    final text = _words.text;
    if (!_isRead || text == _stored) return;
    _stored = text;
    await _app.weekReviews.write(_week.first, text);
  }

  @override
  void dispose() {
    // Leaving in the middle of a sentence keeps it too.
    unawaited(_save());
    _words.dispose();
    _records.dispose();
    super.dispose();
  }

  void _go(ReviewStep step) {
    unawaited(_save());
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = step);
  }

  Future<void> _finish() async {
    await _save();
    await _app.weekReviews.finish(_week.first);
    if (!mounted) return;
    _app.feedback.play(FeedbackToken.success);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _records,
    builder: (context, _) {
      final l10n = context.l10n;
      final index = _step.index;
      final isLast = index == ReviewStep.values.length - 1;
      final data = _records.data;
      return InsightPage(
        // Each step starts at its top.
        key: ValueKey<ReviewStep>(_step),
        title: l10n.reviewTitle,
        closes: true,
        bottom: Row(
          children: <Widget>[
            if (index > 0) ...<Widget>[
              Expanded(
                child: GhostButton(
                  label: l10n.actionBack,
                  onPressed: () => _go(ReviewStep.values[index - 1]),
                ),
              ),
              const SizedBox(width: AppSpacing.tileGap),
            ],
            Expanded(
              flex: 2,
              child: PrimaryButton(
                label: isLast ? l10n.reviewFinish : l10n.reviewNext,
                onPressed: isLast
                    ? () => unawaited(_finish())
                    : () => _go(ReviewStep.values[index + 1]),
              ),
            ),
          ],
        ),
        main: <Widget>[
          _Progress(step: index, count: ReviewStep.values.length),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Semantics(header: true, child: Text(_title(context), style: AppText.title)),
                const SizedBox(height: 2),
                Text(_note(context), style: AppText.caption),
              ],
            ),
          ),
          if (_isRead && data != null)
            ...switch (_step) {
              ReviewStep.report => _reportStep(context),
              ReviewStep.wins => _winsStep(context, data),
              ReviewStep.tasks => _tasksStep(context, data),
              ReviewStep.goals => _goalsStep(context, data),
              ReviewStep.reflection => _reflectionStep(context),
              ReviewStep.plan => _planStep(context, data),
            },
        ],
      );
    },
  );

  String _title(BuildContext context) {
    final l10n = context.l10n;
    return switch (_step) {
      ReviewStep.report => l10n.reviewReport,
      ReviewStep.wins => l10n.reviewWins,
      ReviewStep.tasks => l10n.reviewTasks,
      ReviewStep.goals => l10n.reviewGoals,
      ReviewStep.reflection => l10n.reviewReflection,
      ReviewStep.plan => l10n.reviewPlan,
    };
  }

  String _note(BuildContext context) {
    final l10n = context.l10n;
    return switch (_step) {
      ReviewStep.report => reportDates(context, ReportKind.week, _week.first, _app.today),
      ReviewStep.wins => l10n.reviewWinsNote,
      ReviewStep.tasks => l10n.reviewTasksNote,
      ReviewStep.goals => l10n.reviewGoalsNote,
      ReviewStep.reflection => l10n.reviewReflectionNote,
      ReviewStep.plan => reportDates(
        context,
        ReportKind.week,
        DateSpan.weekOf(_app.today).first,
        _app.today,
      ),
    };
  }

  // The steps

  List<Widget> _reportStep(BuildContext context) => <Widget>[
    if (_report case final report?)
      ReportLetter(report: report)
    else
      InsightNote(context.l10n.reportsNothing),
  ];

  List<Widget> _winsStep(BuildContext context, InsightsData data) {
    final language = reportLanguageOf(context);
    final facts = <Fact>[
      for (final fact in _report?.facts.facts ?? const <Fact>[])
        if (fact.kind.role == ReportRole.highlight) fact,
    ]..sort((a, b) => b.interest.compareTo(a.interest));
    final seen = <String?>{};
    final wins = <Fact>[
      for (final fact in facts)
        if (fact.trackerId == null || seen.add(fact.trackerId)) fact,
    ];
    final finished = <Task>[
      for (final task in data.tasks)
        if (task.completion case final completion? when _week.contains(completion.day)) task,
    ];
    return <Widget>[
      if (wins.isEmpty && finished.isEmpty) InsightNote(context.l10n.reviewNoWins),
      if (wins.isNotEmpty)
        GroupedList(
          children: <Widget>[
            for (final fact in wins.take(7))
              GroupedRow(
                leading: ColorDot(
                  color: switch (data.history(fact.trackerId)?.tracker.color) {
                    null => AppColors.ink,
                    final color => Color(color),
                  },
                ),
                title: _briefly(fact, language),
                showChevron: true,
                onPressed: () => openRecordsBehind(
                  context,
                  title: context.l10n.reportsBehind,
                  note: _briefly(fact, language),
                  trackerIds: <String>[?fact.trackerId],
                  days: fact.days.isEmpty && fact.taskIds.isEmpty ? _week.days : fact.days,
                  taskIds: fact.taskIds,
                ),
              ),
          ],
        ),
      if (finished.isNotEmpty)
        BehindTasks(header: context.l10n.insightsFinished, tasks: finished.take(12).toList()),
    ];
  }

  /// The shortest way the language has of saying it.
  static String _briefly(Fact fact, ReportLanguage language) {
    final phrases = language.phrases[fact.kind]!;
    final phrase = phrases.firstWhere(
      (phrase) => ReportLanguage.marksOf(phrase) == 'd|',
      orElse: () => phrases.first,
    );
    final text = language.fill(phrase, fact, ReportKind.week);
    return text.endsWith('.') ? text.substring(0, text.length - 1) : text;
  }

  List<Widget> _tasksStep(BuildContext context, InsightsData data) {
    final l10n = context.l10n;
    final pending = TaskTriage.pending(data.tasks, data.today, data.rule);
    if (pending.isEmpty) return <Widget>[InsightNote(l10n.reviewNoTasks)];
    return <Widget>[
      BehindTasks(tasks: <Task>[for (final item in pending) item.task]),
      GhostButton(
        label: l10n.reviewDecide(pending.length),
        onPressed: () => unawaited(showTriageSheet(TaskActions(this.context))),
      ),
    ];
  }

  List<Widget> _goalsStep(BuildContext context, InsightsData data) {
    final l10n = context.l10n;
    final use24Hour = MediaQuery.alwaysUse24HourFormatOf(context);
    final text = InsightText.of(context);
    final rows = <Widget>[];
    for (final history in data.histories) {
      final tracker = history.tracker;
      final goal = goalSummary(tracker, l10n, use24Hour: use24Hour);
      if (goal == null || tracker.isArchived || history.type == FieldType.rating) continue;
      final span = TrackerSpan.of(history, _week);
      final waits =
          tracker.history.isNotEmpty && tracker.history.last.effectiveFrom.isAfter(data.today);
      rows.add(
        GroupedRow(
          key: ValueKey<String>(tracker.id),
          leading: ColorDot(color: Color(tracker.color)),
          title: tracker.name,
          subtitle: <String>[
            if (waits) l10n.reviewFromTomorrow(goal) else goal,
            if (span.scheduled > 0) l10n.analyticsTrackerDays(span.met, span.scheduled),
          ].join(l10n.analyticsListSeparator),
          value: span.adherence == null ? null : text.percent(span.adherence!),
          showChevron: true,
          onPressed: () => unawaited(_adjust(tracker)),
        ),
      );
    }
    final hint = _report?.facts.facts.where((f) => f.kind == FactKind.smallerGoal).firstOrNull;
    return <Widget>[
      if (rows.isEmpty) InsightNote(l10n.reviewNoGoals) else GroupedList(children: rows),
      if (hint != null)
        InsightNote(
          reportLanguageOf(context).fill(
            reportLanguageOf(context).phrases[FactKind.smallerGoal]!.first,
            hint,
            ReportKind.week,
          ),
        ),
    ];
  }

  Future<void> _adjust(Tracker tracker) async {
    final l10n = context.l10n;
    final toasts = UndoToastHost.of(context)..dismiss();
    final field = tracker.primaryField!;
    var goal = tracker.goal;
    Future<bool> ask(String title, double? value, Goal Function(double value) change) async {
      double? typed = value;
      final done = await showGoalValueSheet(
        context,
        title: title,
        field: field,
        value: value,
        onChanged: (value) => typed = value,
      );
      if (done && typed != null) goal = change(typed!);
      return done && typed != null;
    }

    switch (goal.type) {
      case GoalType.none:
        return;
      case GoalType.atLeast:
        if (!await ask(tracker.name, goal.lower, Goal.atLeast)) return;
      case GoalType.atMost:
        if (!await ask(tracker.name, goal.upper, Goal.atMost)) return;
      case GoalType.between:
        final upper = goal.upper!;
        if (!await ask(l10n.reviewFrom(tracker.name), goal.lower, (v) => Goal.between(v, upper))) {
          return;
        }
        final lower = goal.lower!;
        if (!mounted) return;
        if (!await ask(l10n.reviewTo(tracker.name), upper, (v) => Goal.between(lower, v))) return;
    }
    if (goal == tracker.goal || !mounted) return;
    // A goal that cannot be, such as zero or a range the wrong way round.
    if (tracker.copyWith(goal: goal).validate().isNotEmpty) {
      _app.feedback.play(FeedbackToken.error);
      return;
    }
    final undo = await _app.trackerService.setGoalFromTomorrow(tracker.id, goal);
    _app.feedback.play(FeedbackToken.success);
    toasts.show(
      UndoToastData(
        message: l10n.reviewGoalChanged(tracker.name),
        undoLabel: l10n.actionUndo,
        onUndo: undo.undo,
      ),
    );
  }

  List<Widget> _reflectionStep(BuildContext context) {
    final l10n = context.l10n;
    final prompts = <String>[l10n.reviewPromptA, l10n.reviewPromptB, l10n.reviewPromptC];
    // Another set of questions each week would be noise; another first one
    // is enough.
    final first = _week.first.differenceInDays(LogicalDate(2024, 1, 7)) ~/ 7 % prompts.length;
    return <Widget>[
      InsightNote(prompts[first]),
      TextFieldWell(
        controller: _words,
        semanticLabel: l10n.reviewReflection,
        hint: l10n.reviewReflectionHint,
        minLines: 8,
        maxLines: 18,
        keyboardType: TextInputType.multiline,
        textInputAction: TextInputAction.newline,
      ),
      InsightNote(l10n.reviewSaved, quiet: true),
    ];
  }

  List<Widget> _planStep(BuildContext context, InsightsData data) {
    final l10n = context.l10n;
    final dates = AnalyticsText.of(context);
    final ahead = DateSpan.weekOf(data.today);
    final open = data.tasks.where((task) => task.isOpen && !task.isDeleted).toList();
    final loose =
        <Task>[
          for (final task in open)
            if (task.workDate == null) task,
        ]..sort((a, b) {
          // What must be done first comes first.
          final x = a.deadline?.date.key ?? 99999999;
          final y = b.deadline?.date.key ?? 99999999;
          return x != y ? x.compareTo(y) : b.priority.index.compareTo(a.priority.index);
        });
    return <Widget>[
      GroupedList(
        footer: l10n.reviewPlanNote,
        children: <Widget>[
          for (final day in ahead.days)
            if (!day.isBefore(data.today))
              _day(context, dates, day, open.where((task) => task.isPlannedFor(day)).toList()),
        ],
      ),
      if (loose.isNotEmpty)
        GroupedList(
          header: l10n.reviewNoDayYet,
          children: <Widget>[
            for (final task in loose.take(8))
              GroupedRow(
                key: ValueKey<String>(task.id),
                title: task.title,
                subtitle: task.deadline == null
                    ? null
                    : l10n.insightsTaskDue(dates.day(task.deadline!.date, today: data.today)),
                value: l10n.reviewPickDay,
                onPressed: () => unawaited(_place(task)),
              ),
          ],
        ),
    ];
  }

  Widget _day(BuildContext context, AnalyticsText dates, LogicalDate day, List<Task> tasks) =>
      GroupedRow(
        title: dates.day(day),
        subtitle: tasks.isEmpty
            ? null
            : tasks
                  .map((task) => AnalyticsText.isolate(task.title))
                  .join(context.l10n.analyticsListSeparator),
        value: tasks.isEmpty ? null : AppFormat.ltr('${tasks.length}'),
        trailing: IconCircleButton(
          tone: CircleTone.plain,
          icon: const GlyphIcon(Glyph.plus, size: 14, color: AppColors.muted),
          semanticLabel: context.l10n.reviewAddTask(dates.day(day)),
          onPressed: () => unawaited(
            pushPage<void>(
              Navigator.of(context),
              (_) => TaskEditorScreen(
                draft: _app.tasks.tasks.draft().copyWith(workDate: TaskDate(day)),
              ),
            ),
          ),
        ),
      );

  Future<void> _place(Task task) async {
    final today = _app.today;
    final choice = await showDateSheet(
      context,
      title: task.title,
      value: null,
      allowsTime: false,
      allowsNone: false,
      first: today,
    );
    final day = choice?.date?.date;
    if (day == null || !mounted) return;
    await TaskActions(context).planFor(<Task>[task], day);
  }
}

/// How far the review has come: one mark for each step.
class _Progress extends StatelessWidget {
  const _Progress({required this.step, required this.count});

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.reviewStepOf(step + 1, count),
    child: GeometryLtr(
      child: Row(
        children: <Widget>[
          for (var i = 0; i < count; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: SizedBox(
                height: 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: i <= step ? AppColors.ink : AppColors.hairline,
                    borderRadius: AppRadii.pillBorder,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
