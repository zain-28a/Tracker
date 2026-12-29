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
import '../library/library_title.dart' show openSettings;
import '../slots/timeline_slot.dart';
import '../tasks/timer/live_timer.dart';
import '../today/today_screen.dart';
import 'shell_destinations.dart';
import 'shell_metrics.dart';
import 'shell_scope.dart';
import 'widgets/add_button.dart';
import 'widgets/live_timer_pill.dart';
import 'widgets/shell_pager.dart';
import 'widgets/shell_sidebar.dart';
import 'widgets/shell_tab_bar.dart';
import 'widgets/wordmark.dart';

export 'shell_destinations.dart' show ShellTab;

/// The frame of the app: the glass top bar, the current tab's screen and the
/// glass bottom bar with the add button in its cradle. On a laptop a sidebar
/// takes the place of both bars.
///
/// Screens fill the whole frame and scroll under both bars;
/// [ShellMetrics.scrollPadding] keeps their content clear at rest. The shell
/// listens to their scrolling and switches a bar's backdrop filter off while
/// nothing lies beneath it. The bars stand still; the screens change beneath
/// them, side by side (owner decision 56).
class AppShell extends StatefulWidget {
  /// Creates the shell, open on Today. [timeline] is replaced in tests only.
  const AppShell({super.key, this.timeline = timelineSlot});

  /// The Timeline tab, if there is one.
  final TimelineSlot timeline;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with SingleTickerProviderStateMixin {
  late final ShellPagerController _pager = ShellPagerController(vsync: this, count: _tabs.length);

  final LibraryState _library = LibraryState();
  final ShellPlaces _places = ShellPlaces();
  late final LiveTimers _timers;

  /// Keeps the screens when a resize swaps the bars for the sidebar.
  final GlobalKey _views = GlobalKey();

  late final List<ShellTab> _tabs = ShellTab.available(widget.timeline);

  ShellTab get _tab => _tabs[_pager.page.value];

  /// What is on screen: a tab, or the open part of the Library.
  Enum get _place => _tab == ShellTab.library ? _library.section : _tab;

  /// What lies under the bars in each tab that has been laid out.
  final Map<ShellTab, _Beneath> _beneath = <ShellTab, _Beneath>{};

  /// What lies under the bars now: of the open tab, and while the pages move
  /// also of the one beside it.
  final ValueNotifier<_Beneath> _underBars = ValueNotifier<_Beneath>((top: false, bottom: false));

  final Map<ShellTab, ScrollController> _scroll = <ShellTab, ScrollController>{
    for (final tab in ShellTab.values) tab: ScrollController(debugLabel: tab.name),
  };

  @override
  void initState() {
    super.initState();
    _pager.addListener(_readBars);
    _timers = LiveTimers(AppScope.of(context).repositories);
  }

  @override
  void dispose() {
    _pager.dispose();
    _underBars.dispose();
    for (final controller in _scroll.values) {
      controller.dispose();
    }
    _library.dispose();
    _places.dispose();
    _timers.dispose();
    super.dispose();
  }

  void _select(ShellTab tab) {
    if (tab == _tab) {
      if (!_places.reselect(_place)) _scrollToTop(tab);
    } else {
      _pager.goTo(_tabs.indexOf(tab), policy: MotionPolicy.of(context));
    }
  }

  void _openLibrary(LibrarySection section) {
    if (_place == section) return _select(ShellTab.library);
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
    _beneath[tab] = (top: metrics.extentBefore > 0.5, bottom: metrics.extentAfter > 0.5);
    _readBars();
  }

  void _readBars() {
    var top = false, bottom = false;
    for (final MapEntry(key: tab, value: beneath) in _beneath.entries) {
      if (!_pager.isVisible(_tabs.indexOf(tab))) continue;
      top |= beneath.top;
      bottom |= beneath.bottom;
    }
    _underBars.value = (top: top, bottom: bottom);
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

  Widget _screens() => ShellPager(key: _views, controller: _pager, builder: _screen);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final hasSidebar = width >= ShellMetrics.sidebarFrom;
    return ShellScope(
      hasSidebar: hasSidebar,
      openLibrary: _openLibrary,
      places: _places,
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[_pager.page, _places]),
        child: Scaffold(
          backgroundColor: AppColors.black,
          resizeToAvoidBottomInset: false,
          body: hasSidebar ? _withSidebar(context, width) : _withBars(context),
        ),
        builder: (context, child) => PopScope(
          // Back closes what is open in the tab, returns to Today, and leaves
          // the app from there.
          canPop: _tab == ShellTab.today && !_places.canStepBack(_place),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !_places.stepBack(_place)) _select(ShellTab.today);
          },
          child: child!,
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
              listenable: Listenable.merge(<Listenable>[_library, _pager.page]),
              builder: (context, _) => ShellSidebar(
                timers: _timers,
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
              valueListenable: _underBars,
              builder: (context, beneath, _) => GlassTopBar(
                contentUnderneath: beneath.top,
                leading: const Wordmark(),
                trailing: _trailing(context),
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
              valueListenable: _underBars,
              builder: (context, beneath, child) => GlassBottomBar(
                contentUnderneath: beneath.bottom,
                button: AddButton(onPressed: _add),
                child: child!,
              ),
              child: ShellTabBar(
                destinations: <ShellDestination>[for (final tab in _tabs) tab.destination(l10n)],
                leading: _tabs.indexOf(ShellTab.analytics),
                pager: _pager,
                indicator: AppScope.settingsOf(context).barIndicator,
                onSelected: (index) => _select(_tabs[index]),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The settings in the corner (owner decision 63) and beside them the live
  /// timers, where no tile shows them. The timers give way on a narrow screen,
  /// never the name of the app.
  Widget _trailing(BuildContext context) {
    final width = math.min(MediaQuery.sizeOf(context).width, ShellMetrics.contentMaxWidth);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: math.max(120, width - Wordmark.room)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Flexible(
            child: ValueListenableBuilder<int>(
              valueListenable: _pager.page,
              builder: (context, _, _) => _tab == ShellTab.today
                  ? const SizedBox.shrink()
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: LiveTimerPill(timers: _timers),
                    ),
            ),
          ),
          IconCircleButton(
            icon: const Icon(Icons.settings_outlined, size: 19, color: AppColors.ink),
            semanticLabel: context.l10n.shellOpenSettings,
            onPressed: () => openSettings(context),
          ),
        ],
      ),
    );
  }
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
