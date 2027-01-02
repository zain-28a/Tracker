import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/models.dart';
import '../../ui/charts/charts.dart';
import '../../ui/controls/controls.dart';
import '../arrange/arrange_list.dart';
import '../arrange/arrange_trigger.dart';
import '../auto_fill/auto_fill_notices.dart';
import '../entry/add_sheet.dart';
import '../entry/entry_sheet.dart';
import '../entry/timer/timer_flow.dart';
import '../reports/widgets/week_review_tile.dart';
import '../screen_time/screen_time_tile.dart';
import '../shell/shell_destinations.dart';
import '../shell/shell_metrics.dart';
import '../shell/shell_scope.dart';
import '../slots/notes_slot.dart';
import '../trackers/editor/editor_templates.dart';
import '../trackers/editor/widgets/template_tiles.dart';
import '../trackers/tracker_badge.dart';
import '../trackers/tracker_editor_screen.dart';
import 'today_actions.dart';
import 'today_controller.dart';
import 'today_planning.dart';
import 'today_snapshot.dart';
import 'widgets/appointments_section.dart';
import 'widgets/board_entrance.dart';
import 'widgets/plan_section.dart';
import 'widgets/spring_reveal.dart';
import 'widgets/timer_stack.dart';
import 'widgets/today_hero.dart';
import 'widgets/today_row.dart';
import 'widgets/welcome_tile.dart';

/// The sections of the Today screen, in their default order (owner decision
/// 62). The user may reorder and hide them.
enum TodaySection { strip, adherence, timers, plan, trackers, appointments, note }

/// The Today tab, by default in the order the owner decided (62): the day strip, the
/// overall adherence, the live timers, the plan of the day, today's trackers,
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
    screenDays: _app.screenTime.watchDays(),
  )..addListener(_enter);
  late final TodayPlanning _planning = TodayPlanning(_app);
  late final Listenable _all = Listenable.merge(<Listenable>[_controller, _planning]);
  late final TodayActions _actions = TodayActions(_app);
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: BoardEntrance.duration,
  );

  /// Where the page was left when the edit mode was entered.
  double _left = 0;

  bool _arranging = false;

  /// Whether the edit mode is on the trackers rather than on the sections.
  bool _arrangingTrackers = false;

  void _arrange(bool on, {bool trackers = false}) {
    if (on) UndoToastHost.maybeOf(context)?.dismiss();
    // The page's own controller, which its tab scrolls to the top by.
    final scroll = PrimaryScrollController.of(context);
    if (on && !_arranging && scroll.hasClients) _left = scroll.offset;
    setState(() {
      _arranging = on;
      _arrangingTrackers = trackers;
    });
    // The edit mode begins at its top, and leaving it gives the place back.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients) return;
      scroll.jumpTo(on ? 0 : _left.clamp(0, scroll.position.maxScrollExtent));
    });
  }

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

  void _startTimer(Tracker tracker) => unawaited(startTrackerTimer(context, trackerId: tracker.id));

  @override
  Widget build(BuildContext context) => ShellPlace(
    name: ShellTab.today,
    onBack: _arranging ? () => _arrange(false) : null,
    child: ColoredBox(
      color: AppColors.black,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final padding = ShellMetrics.scrollPadding(context, constraints.maxWidth);
          final width = constraints.maxWidth - padding.horizontal;
          final layout = AppScope.settingsOf(context).todayLayout;
          return ListenableBuilder(
            listenable: _all,
            builder: (context, _) => PageScroll(
              primary: true,
              padding: padding,
              child: _arranging
                  ? _editor(context, layout, padding)
                  : switch (_controller.snapshot) {
                      // Both at once, so that nothing moves aside for a late
                      // part.
                      final snapshot? when _planning.isReady => _board(
                        context,
                        snapshot,
                        layout,
                        wide: width >= _twoColumnWidth,
                      ),
                      _ => const SizedBox(width: double.infinity),
                    },
            ),
          );
        },
      ),
    ),
  );

  Widget _editor(BuildContext context, SectionLayout layout, EdgeInsets bars) {
    final l10n = context.l10n;
    final trackers = _controller.snapshot?.trackers ?? const <Tracker>[];
    // With one tracker there is nothing to order.
    final canOrder = trackers.length > 1;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.compactMaxWidth),
        child: ArrangeList<TodaySection>(
          sections: TodaySection.values,
          layout: layout,
          label: (section) => switch (section) {
            TodaySection.strip => l10n.arrangeDayStrip,
            TodaySection.adherence => l10n.arrangeAdherence,
            TodaySection.timers => l10n.arrangeTimers,
            TodaySection.plan => l10n.arrangePlan,
            TodaySection.trackers => l10n.arrangeTrackers,
            TodaySection.appointments => l10n.arrangeAppointments,
            TodaySection.note => l10n.arrangeQuickNote,
          },
          onChanged: (next) =>
              unawaited(_app.settings.update((s) => s.copyWith(todayLayout: next))),
          onDone: () => _arrange(false),
          tabs: !canOrder
              ? null
              : SegmentedControl<bool>(
                  segments: <Segment<bool>>[
                    Segment<bool>(value: false, label: l10n.arrangeTabSections),
                    Segment<bool>(value: true, label: l10n.arrangeTrackers),
                  ],
                  selected: _arrangingTrackers,
                  onChanged: (next) => setState(() => _arrangingTrackers = next),
                ),
          other: canOrder && _arrangingTrackers ? _trackerOrder(context, trackers, bars) : null,
        ),
      ),
    );
  }

  /// The trackers as tiles to drag. The order is the one the Library has.
  Widget _trackerOrder(BuildContext context, List<Tracker> trackers, EdgeInsets bars) {
    final byId = <String, Tracker>{for (final tracker in trackers) tracker.id: tracker};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(context.l10n.arrangeTrackersHint, style: AppText.caption),
        const SizedBox(height: AppSpacing.md),
        ArrangeRows<String>(
          items: <String>[for (final tracker in trackers) tracker.id],
          label: (id) => byId[id]!.name,
          leading: (id) => TrackerBadge.of(byId[id]!),
          scrollInsets: bars,
          onReorder: (ids) => unawaited(_app.trackerService.reorder(ids)),
        ),
      ],
    );
  }

  Widget _board(
    BuildContext context,
    TodaySnapshot snapshot,
    SectionLayout layout, {
    required bool wide,
  }) {
    const gap = SizedBox(width: AppSpacing.tileGap, height: AppSpacing.tileGap);
    final hasPlanning = _planning.hasPlan || _planning.appointments.isNotEmpty;
    final live = _planning.timers.value;
    final order = layout.arrange(TodaySection.values);

    Widget? contentOf(TodaySection section) {
      if (layout.hidden.contains(section.name)) return null;
      return switch (section) {
        // The offer of a review goes with the day line it follows.
        TodaySection.strip => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[_strip(context, snapshot), const WeekReviewTile()],
        ),
        // Screen time stands under the figure it may move.
        TodaySection.adherence => _adherencePart(context, snapshot, wide: wide),
        TodaySection.timers => live.isEmpty ? null : TimerStack(timers: live),
        TodaySection.plan => _planning.hasPlan ? PlanSection(planning: _planning) : null,
        TodaySection.trackers => _trackerPart(context, snapshot, hasPlanning: hasPlanning),
        TodaySection.appointments =>
          _planning.appointments.isEmpty ? null : AppointmentsSection(planning: _planning),
        TodaySection.note => notesSlot.today?.call(context),
      };
    }

    final contents = <TodaySection, Widget?>{
      for (final section in order) section: contentOf(section),
    };
    final first = order.where((section) => contents[section] != null).firstOrNull;

    // Two columns only when there is something for both. The figures stand in
    // the first and the lists in the second, each in the user's order; the day
    // line spans both, where the user put it among them.
    const figures = <TodaySection>{TodaySection.adherence, TodaySection.timers, TodaySection.plan};
    final columned = wide && figures.any((section) => contents[section] != null);

    // What stands at the top has no gap above it: on a wide screen the first of
    // both columns, unless the day line comes before them.
    final top = <TodaySection>{?first};
    if (columned && first != TodaySection.strip) {
      final strip = order.indexOf(TodaySection.strip);
      final hasStrip = contents[TodaySection.strip] != null;
      final beside = order.where(
        (section) =>
            contents[section] != null &&
            figures.contains(section) != figures.contains(first) &&
            section != TodaySection.strip &&
            (!hasStrip || order.indexOf(section) < strip),
      );
      top.addAll(beside.take(1));
    }

    // Each part brings the gap above it, so that it closes with the part.
    Widget part(TodaySection section) {
      final child = contents[section];
      return SpringReveal(
        key: ValueKey<TodaySection>(section),
        child: child == null
            ? null
            : Padding(
                padding: EdgeInsets.only(top: top.contains(section) ? 0 : AppSpacing.tileGap),
                child: _entering(
                  order.indexOf(section),
                  ArrangeTrigger(
                    onArrange: () => _arrange(true, trackers: section == TodaySection.trackers),
                    child: child,
                  ),
                ),
              ),
      );
    }

    // With the day line hidden, the offer still comes, ahead of the rest.
    final lead = contents[TodaySection.strip] == null
        ? const WeekReviewTile(leads: true)
        : const SizedBox.shrink();
    final foot = <Widget>[
      if (first == null && layout.hidden.isNotEmpty)
        DepthTile(child: EmptyState(message: context.l10n.arrangeAllHidden)),
      if (snapshot.hasTrackers || hasPlanning || layout.hidden.isNotEmpty) ...<Widget>[
        gap,
        ArrangeButton(onPressed: () => _arrange(true)),
      ],
    ];

    if (columned) {
      Widget columns(Iterable<TodaySection> sections) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final left in <bool>[true, false]) ...<Widget>[
            if (!left) gap,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final section in sections)
                    if (figures.contains(section) == left) part(section),
                ],
              ),
            ),
          ],
        ],
      );
      final strip = order.indexOf(TodaySection.strip);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          lead,
          if (strip > 0) columns(order.take(strip)),
          part(TodaySection.strip),
          columns(order.skip(strip + 1)),
          ...foot,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[lead, for (final section in order) part(section), ...foot],
    );
  }

  Widget? _adherencePart(BuildContext context, TodaySnapshot snapshot, {required bool wide}) {
    final hero = snapshot.hasAdherence
        ? TodayHero(week: snapshot.week, chartHeight: wide ? 120 : 70)
        : null;
    final screen =
        _app.screenTimeSource.isSupported && AppScope.settingsOf(context).screenTimeEnabled;
    if (!screen) return hero;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[?hero, const ScreenTimeTile(compact: true)],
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

  Widget _trackers(BuildContext context, TodaySnapshot snapshot) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[const AutoFillNotices(), _trackerList(context, snapshot)],
  );

  Widget _trackerList(BuildContext context, TodaySnapshot snapshot) {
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (snapshot.trackers.length > 1)
          Row(
            children: <Widget>[
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding),
                  child: Semantics(
                    header: true,
                    child: Text(context.l10n.arrangeTrackers, style: AppText.caption),
                  ),
                ),
              ),
              AppChip(
                label: context.l10n.todayReorder,
                onPressed: () => _arrange(true, trackers: true),
              ),
            ],
          ),
        GroupedList(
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
        ),
      ],
    );
  }
}
