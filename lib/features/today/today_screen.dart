import 'dart:async';

import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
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
import '../shell/shell_metrics.dart';
import '../trackers/editor/editor_templates.dart';
import '../trackers/editor/widgets/template_tiles.dart';
import '../trackers/tracker_editor_screen.dart';
import 'today_actions.dart';
import 'today_controller.dart';
import 'today_snapshot.dart';
import 'widgets/board_entrance.dart';
import 'widgets/spring_reveal.dart';
import 'widgets/timer_tile.dart';
import 'widgets/today_hero.dart';
import 'widgets/today_row.dart';
import 'widgets/welcome_tile.dart';

/// The Today tab: the day strip, the day's overall adherence, the running
/// timer and today's trackers.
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
    _entrance.dispose();
    super.dispose();
  }

  void _createTracker([EditorTemplate? template]) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => TrackerEditorScreen(template: template)));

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

  void _openTimer() {
    UndoToastHost.of(context).dismiss();
    unawaited(showTimerSheet(context));
  }

  void _startTimer(Tracker tracker) {
    // With another timer live, the start asks in a sheet first.
    if (_controller.snapshot?.timer != null) UndoToastHost.of(context).dismiss();
    unawaited(startTrackerTimer(context, trackerId: tracker.id));
  }

  void _setPaused(bool paused) {
    final timer = _app.timerService;
    unawaited(paused ? timer.pause() : timer.resume());
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.black,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final padding = ShellMetrics.scrollPadding(context, constraints.maxWidth);
        final width = constraints.maxWidth - padding.horizontal;
        return ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => SingleChildScrollView(
            padding: padding,
            child: switch (_controller.snapshot) {
              null => const SizedBox(width: double.infinity),
              final snapshot => _board(context, snapshot, wide: width >= _twoColumnWidth),
            },
          ),
        );
      },
    ),
  );

  Widget _board(BuildContext context, TodaySnapshot snapshot, {required bool wide}) {
    const gap = SizedBox(width: AppSpacing.tileGap, height: AppSpacing.tileGap);
    final strip = _entering(0, _strip(context, snapshot));
    if (!snapshot.hasTrackers) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          strip,
          gap,
          _entering(1, WelcomeTile(onCreate: _createTracker)),
          _entering(2, TemplateTiles(onChosen: _createTracker)),
        ],
      );
    }
    final figures = <Widget>[
      if (snapshot.hasAdherence)
        _entering(1, TodayHero(week: snapshot.week, chartHeight: wide ? 120 : 70)),
      SpringReveal(
        child: switch ((snapshot.timer, snapshot.timedTracker)) {
          (final timer?, final tracker?) => Padding(
            padding: EdgeInsets.only(top: snapshot.hasAdherence ? AppSpacing.tileGap : 0),
            child: TimerTile(
              timer: timer,
              tracker: tracker,
              onOpen: _openTimer,
              onPausedChanged: _setPaused,
              onFinish: () => unawaited(finishLiveTimer(context)),
            ),
          ),
          _ => null,
        },
      ),
    ];
    final list = _entering(2, _trackers(context, snapshot));
    if (wide && (snapshot.hasAdherence || snapshot.timer != null)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          strip,
          gap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: figures),
              ),
              gap,
              Expanded(child: list),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        strip,
        gap,
        ...figures,
        if (snapshot.hasAdherence || snapshot.timer != null) gap,
        list,
      ],
    );
  }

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
