import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' show Icons, Scaffold;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/app_curves.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../ui/controls/controls.dart';
import '../../ui/glass/glass.dart';
import '../analytics/analytics_screen.dart';
import '../entry/add_sheet.dart';
import '../library/library_screen.dart';
import '../library/library_state.dart';
import '../library/library_tabs.dart' show openSettings;
import '../slots/timeline_slot.dart';
import '../tasks/timer/live_timer.dart';
import '../today/today_screen.dart';
import 'shell_destinations.dart';
import 'shell_metrics.dart';
import 'shell_scope.dart';
import 'widgets/add_button.dart';
import 'widgets/live_timer_pill.dart';
import 'widgets/shell_sidebar.dart';
import 'widgets/shell_tab_bar.dart';
import 'widgets/shell_tab_view.dart';
import 'widgets/wordmark.dart';

export 'shell_destinations.dart' show ShellTab;

/// The frame of the app: the glass top bar, the current tab's screen and the
/// glass bottom bar with the add button in its cradle. On a laptop a sidebar
/// takes the place of both bars.
///
/// Screens fill the whole frame and scroll under both bars;
/// [ShellMetrics.scrollPadding] keeps their content clear at rest. The shell
/// listens to their scrolling and switches a bar's backdrop filter off while
/// nothing lies beneath it.
class AppShell extends StatefulWidget {
  /// Creates the shell, open on Today. [timeline] is replaced in tests only.
  const AppShell({super.key, this.timeline = timelineSlot});

  /// The Timeline tab, if there is one.
  final TimelineSlot timeline;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  ShellTab _tab = ShellTab.today;

  final LibraryState _library = LibraryState();
  late final LiveTimerWatcher _timer;

  /// Keeps the screens when a resize swaps the bars for the sidebar.
  final GlobalKey _views = GlobalKey();

  /// What lies under the bars, for each tab.
  final Map<ShellTab, ValueNotifier<_Beneath>> _beneath = <ShellTab, ValueNotifier<_Beneath>>{
    for (final tab in ShellTab.values) tab: ValueNotifier<_Beneath>((top: false, bottom: false)),
  };

  final Map<ShellTab, ScrollController> _scroll = <ShellTab, ScrollController>{
    for (final tab in ShellTab.values) tab: ScrollController(debugLabel: tab.name),
  };

  List<ShellTab> get _tabs => ShellTab.available(widget.timeline);

  @override
  void initState() {
    super.initState();
    _timer = LiveTimerWatcher(AppScope.of(context).repositories);
  }

  @override
  void dispose() {
    for (final notifier in _beneath.values) {
      notifier.dispose();
    }
    for (final controller in _scroll.values) {
      controller.dispose();
    }
    _library.dispose();
    _timer.dispose();
    super.dispose();
  }

  void _select(ShellTab tab) {
    if (tab == _tab) {
      _scrollToTop(tab);
    } else {
      setState(() => _tab = tab);
    }
  }

  void _openLibrary(LibrarySection section) {
    if (_tab == ShellTab.library && _library.section == section) return _scrollToTop(_tab);
    _library.section = section;
    if (_tab != ShellTab.library) _select(ShellTab.library);
  }

  /// Tapping the current tab again returns its screen to the top.
  void _scrollToTop(ShellTab tab) {
    final policy = MotionPolicy.of(context);
    final controller = tab == ShellTab.library
        ? _library.scrollOf(_library.section)
        : _scroll[tab]!;
    for (final position in controller.positions) {
      if (policy.allowsSpatial) {
        position.animateTo(0, duration: AppDurations.page, curve: AppCurves.standard);
      } else {
        position.jumpTo(0);
      }
    }
  }

  void _add() {
    // An undo toast would lie over the sheet.
    UndoToastHost.maybeOf(context)?.dismiss();
    unawaited(showAddSheet(context));
  }

  void _readMetrics(ShellTab tab, ScrollMetrics metrics) {
    if (metrics.axis != Axis.vertical) return;
    // Half a pixel, so that a spring's last fraction does not count.
    _beneath[tab]!.value = (top: metrics.extentBefore > 0.5, bottom: metrics.extentAfter > 0.5);
  }

  Widget _screen(BuildContext context, int index) {
    final tab = _tabs[index];
    return PrimaryScrollController(
      controller: _scroll[tab]!,
      // On a laptop too: the page keys and the tab's return to the top.
      automaticallyInheritForPlatforms: TargetPlatform.values.toSet(),
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (notification) {
          if (notification.depth == 0) _readMetrics(tab, notification.metrics);
          return false;
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.depth == 0) _readMetrics(tab, notification.metrics);
            return false;
          },
          child: switch (tab) {
            ShellTab.today => const TodayScreen(),
            ShellTab.timeline => widget.timeline.tab!(context),
            ShellTab.analytics => const AnalyticsScreen(),
            ShellTab.library => LibraryScreen(state: _library),
          },
        ),
      ),
    );
  }

  Widget _screens() =>
      ShellTabView(key: _views, index: _tabs.indexOf(_tab), count: _tabs.length, builder: _screen);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final hasSidebar = width >= ShellMetrics.sidebarFrom;
    return PopScope(
      // Back returns to Today first, and leaves the app from there.
      canPop: _tab == ShellTab.today,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _tab = ShellTab.today);
      },
      child: ShellScope(
        hasSidebar: hasSidebar,
        openLibrary: _openLibrary,
        child: Scaffold(
          backgroundColor: AppColors.black,
          resizeToAvoidBottomInset: false,
          body: hasSidebar ? _withSidebar(context, width) : _withBars(context),
        ),
      ),
    );
  }

  Widget _withSidebar(BuildContext context, double width) {
    final l10n = context.l10n;
    final media = MediaQuery.of(context);
    return GeometryLtr(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: ShellMetrics.sidebarWidth,
            child: ListenableBuilder(
              listenable: _library,
              builder: (context, _) => ShellSidebar(
                timer: _timer,
                onAdd: _add,
                items: <SidebarItem>[
                  for (final tab in _tabs) ...<SidebarItem>[
                    SidebarItem(
                      label: tab.label(l10n),
                      icon: tab == _tab ? tab.selectedIcon : tab.icon,
                      selected: tab == _tab,
                      onPressed: () => _select(tab),
                    ),
                    if (tab == ShellTab.library)
                      for (final section in LibrarySection.available())
                        SidebarItem(
                          label: section.label(l10n),
                          isPart: true,
                          selected: tab == _tab && section == _library.section,
                          onPressed: () => _openLibrary(section),
                        ),
                  ],
                ],
                footer: SidebarItem(
                  label: l10n.tabSettings,
                  icon: Icons.settings_outlined,
                  selected: false,
                  onPressed: () => openSettings(context),
                ),
              ),
            ),
          ),
          Expanded(
            // The screens measure the room they have, not the window.
            child: MediaQuery(
              data: media.copyWith(
                size: Size(width - ShellMetrics.sidebarWidth, media.size.height),
                padding: media.padding.copyWith(left: 0),
                viewPadding: media.viewPadding.copyWith(left: 0),
              ),
              child: ReadingDirection(child: _screens()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _withBars(BuildContext context) {
    final l10n = context.l10n;
    final safe = MediaQuery.viewPaddingOf(context);
    final tabs = _tabs;
    return Stack(
      children: <Widget>[
        Positioned.fill(child: _screens()),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: _Centred(
            maxWidth: ShellMetrics.contentMaxWidth,
            child: ValueListenableBuilder<_Beneath>(
              valueListenable: _beneath[_tab]!,
              builder: (context, beneath, _) => GlassTopBar(
                contentUnderneath: beneath.top,
                leading: const Wordmark(),
                trailing: _trailing(),
              ),
            ),
          ),
        ),
        Positioned(
          left: math.max(AppSizes.bottomBarInset, safe.left),
          right: math.max(AppSizes.bottomBarInset, safe.right),
          bottom: ShellMetrics.bottomBarOffset(context),
          child: _Centred(
            maxWidth: ShellMetrics.bottomBarMaxWidth,
            child: ValueListenableBuilder<_Beneath>(
              valueListenable: _beneath[_tab]!,
              builder: (context, beneath, child) => GlassBottomBar(
                contentUnderneath: beneath.bottom,
                button: AddButton(onPressed: _add),
                child: child!,
              ),
              child: ShellTabBar(
                labels: <String>[for (final tab in tabs) tab.label(l10n)],
                selected: tabs.indexOf(_tab),
                onSelected: (index) => _select(tabs[index]),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The live timer, where no tile shows it.
  Widget? _trailing() => _tab == ShellTab.today
      ? null
      : ValueListenableBuilder<LiveTimer?>(
          valueListenable: _timer,
          builder: (context, timer, _) =>
              timer == null ? const SizedBox.shrink() : LiveTimerPill(timer: timer),
        );
}

/// Whether content lies under the top and the bottom bar.
typedef _Beneath = ({bool top, bool bottom});

/// Keeps a bar centred on a wide screen without stealing touches beside it.
class _Centred extends StatelessWidget {
  const _Centred({required this.maxWidth, required this.child});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
