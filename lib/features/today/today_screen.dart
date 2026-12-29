import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../domain/models/models.dart';
import '../../ui/charts/charts.dart';
import '../../ui/controls/controls.dart';
import '../entry/add_sheet.dart';
import '../entry/entry_sheet.dart';
import '../entry/timer/timer_flow.dart';
import '../entry/timer/timer_sheet.dart';
import '../reports/widgets/week_review_tile.dart';
import '../shell/shell_metrics.dart';
import '../slots/notes_slot.dart';
import '../tasks/timer/live_timer.dart';
import '../tasks/timer/task_timer_flow.dart';
import '../tasks/timer/task_timer_sheet.dart';
import '../trackers/editor/editor_templates.dart';
import '../trackers/editor/widgets/template_tiles.dart';
import '../trackers/tracker_editor_screen.dart';
import 'today_actions.dart';
import 'today_controller.dart';
import 'today_planning.dart';
import 'today_snapshot.dart';
import 'widgets/appointments_section.dart';
import 'widgets/board_entrance.dart';
import 'widgets/plan_section.dart';
import 'widgets/spring_reveal.dart';
import 'widgets/timer_tile.dart';
import 'widgets/today_hero.dart';
import 'widgets/today_row.dart';
import 'widgets/welcome_tile.dart';

/// The Today tab, in the order the owner decided: the day strip, the running
/// timer, the plan of the day, today's trackers under the overall adherence,
/// the appointments and the quick note. A part with nothing in it is not
/// shown.
///
/// It follows the current logical day and moves on to the next one by itself.
class TodayScreen extends StatefulWidget {
  /// Creates the screen.
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> with SingleTickerProviderStateMixin {
  late final AppServices _app = AppScope.of(context);
  late final TodayController _controller = TodayController(
    clock: _app.clock,
    settings: _app.settings,
    repositories: _app.repositories,
  )..addListener(_enter);
  late final TodayPlanning _planning = TodayPlanning(_app);
  late final Listenable _all = Listenable.merge(<Listenable>[_controller, _planning]);
  late final TodayActions _actions = TodayActions(_app);
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: BoardEntrance.duration,
  );

  /// The narrowest content that puts the figures and the list side by side.
  static const double _twoColumnWidth = 760;

  /// Tiles arrive once, when there is first something to show.
  void _enter() {
    if (_entrance.isAnimating || _entrance.isCompleted) return;
    if (MotionPolicy.of(context).animates) {
      _entrance.forward();
    } else {
      _entrance.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _planning.dispose();
    _entrance.dispose();
    super.dispose();
  }

  void _createTracker([EditorTemplate? template]) => unawaited(
    pushPage<void>(Navigator.of(context), (_) => TrackerEditorScreen(template: template)),
  );

  void _toast(UndoToastHostState host, String message, TakeBack undo) {
    if (!mounted) return;
    host.show(
      UndoToastData(
        message: message,
        undoLabel: context.l10n.actionUndo,
        onUndo: () => unawaited(undo()),
      ),
    );
  }

  void _open(Tracker tracker) {
    // An undo toast would lie over the sheet.
    UndoToastHost.of(context).dismiss();
    unawaited(showEntrySheet(context, trackerId: tracker.id));
  }

  Future<void> _addOne(Tracker tracker) async {
    final host = UndoToastHost.of(context);
    final message = context.l10n.todayOneAdded(tracker.name);
    _toast(host, message, await _actions.addOne(tracker));
  }

  void _openTimer(LiveTimer timer) {
    UndoToastHost.of(context).dismiss();
    unawaited(timer is LiveTaskTimer ? showTaskTimerSheet(context) : showTimerSheet(context));
  }

  void _startTimer(Tracker tracker) {
    // With another timer live, the start asks in a sheet first.
    if (_live != null) UndoToastHost.of(context).dismiss();
    unawaited(startTrackerTimer(context, trackerId: tracker.id));
  }

  void _setPaused(LiveTimer live, bool paused) {
    if (live is LiveTaskTimer) {
      final timer = _app.tasks.timers;
      unawaited(paused ? timer.pause() : timer.resume());
    } else {
      final timer = _app.timerService;
      unawaited(paused ? timer.pause() : timer.resume());
    }
  }

  /// The one live timer, of a tracker or of a task.
  LiveTimer? get _live => switch (_controller.snapshot) {
    TodaySnapshot(timer: final timer?, timedTracker: final tracker?) => LiveTrackerTimer(
      timer,
      tracker,
    ),
    _ => _planning.taskTimer,
  };

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.black,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final padding = ShellMetrics.scrollPadding(context, constraints.maxWidth);
        final width = constraints.maxWidth - padding.horizontal;
        return ListenableBuilder(
          listenable: _all,
          builder: (context, _) => SingleChildScrollView(
            padding: padding,
            child: switch (_controller.snapshot) {
              // Both at once, so that nothing moves aside for a late part.
              final snapshot? when _planning.isReady => _board(
                context,
                snapshot,
                wide: width >= _twoColumnWidth,
              ),
              _ => const SizedBox(width: double.infinity),
            },
          ),
        );
      },
    ),
  );

  Widget _board(BuildContext context, TodaySnapshot snapshot, {required bool wide}) {
    const gap = SizedBox(width: AppSpacing.tileGap, height: AppSpacing.tileGap);
    final strip = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[_entering(0, _strip(context, snapshot)), const WeekReviewTile()],
    );
    final hasPlanning = _planning.hasPlan || _planning.appointments.isNotEmpty;

    // Each part brings the gap above it, so that it closes with the part.
    Widget part(int index, Widget? child) => SpringReveal(
      child: child == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.tileGap),
              child: _entering(index, child),
            ),
    );
    final live = _live;
    final timer = part(
      1,
      live == null
          ? null
          : TimerTile(
              timer: live,
              onOpen: () => _openTimer(live),
              onPausedChanged: (paused) => _setPaused(live, paused),
              onFinish: () => unawaited(
                live is LiveTaskTimer ? finishTaskTimer(context) : finishLiveTimer(context),
              ),
            ),
    );
    final plan = part(2, _planning.hasPlan ? PlanSection(planning: _planning) : null);
    final hero = part(
      3,
      snapshot.hasAdherence ? TodayHero(week: snapshot.week, chartHeight: wide ? 120 : 70) : null,
    );
    final trackers = part(3, _trackerPart(context, snapshot, hasPlanning: hasPlanning));
    final appointments = part(
      4,
      _planning.appointments.isEmpty ? null : AppointmentsSection(planning: _planning),
    );
    final note = part(5, notesSlot.today?.call(context));

    // Two columns only when there is something for both.
    final hasLeft = _planning.hasPlan || _planning.appointments.isNotEmpty || live != null;
    if (wide && (hasLeft || snapshot.hasAdherence)) {
      Widget column(List<Widget> children) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          strip,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              column(<Widget>[timer, plan, if (!hasPlanning) hero, appointments, note]),
              gap,
              column(<Widget>[if (hasPlanning) hero, trackers]),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[strip, timer, plan, hero, trackers, appointments, note],
    );
  }

  /// The trackers of the day, or a word about why there are none. That word is
  /// left out when the day holds something else.
  Widget? _trackerPart(BuildContext context, TodaySnapshot snapshot, {required bool hasPlanning}) {
    if (!snapshot.hasTrackers) return hasPlanning ? null : _noTrackers();
    if (snapshot.items.isEmpty && hasPlanning) return null;
    return _trackers(context, snapshot);
  }

  /// The welcome of a new user, with trackers to begin from.
  Widget _noTrackers() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      WelcomeTile(onCreate: _createTracker),
      TemplateTiles(onChosen: _createTracker),
    ],
  );

  Widget _entering(int index, Widget child) =>
      BoardEntrance(animation: _entrance, index: index, child: child);

  Widget _strip(BuildContext context, TodaySnapshot snapshot) {
    final l10n = context.l10n;
    return DepthTile(
      child: DayStrip(
        date: snapshot.date,
        day: AppScope.settingsOf(context).logicalDay,
        clock: _app.clock,
        ranges: snapshot.strip,
        semanticLabel: l10n.todayStrip(snapshot.strip.length),
        nowLabel: l10n.todayNow,
      ),
    );
  }

  Widget _trackers(BuildContext context, TodaySnapshot snapshot) {
    if (snapshot.items.isEmpty) {
      return DepthTile(
        child: EmptyState(
          message: context.l10n.todayNothingScheduled,
          actionLabel: context.l10n.todayLogEntry,
          onAction: () {
            UndoToastHost.of(context).dismiss();
            unawaited(showAddSheet(context));
          },
        ),
      );
    }
    return GroupedList(
      children: <Widget>[
        for (final item in snapshot.items)
          TodayRow(
            key: ValueKey<String>(item.tracker.id),
            item: item,
            onOpen: () => _open(item.tracker),
            onToggle: (done) => unawaited(_actions.setDone(item.tracker, done: done)),
            onAddOne: () => unawaited(_addOne(item.tracker)),
            onStartTimer: () => _startTimer(item.tracker),
          ),
      ],
    );
  }
}
