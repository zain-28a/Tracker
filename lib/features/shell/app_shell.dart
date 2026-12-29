import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../core/motion/app_curves.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../ui/controls/undo_toast.dart';
import '../../ui/glass/glass.dart';
import '../analytics/analytics_screen.dart';
import '../entry/add_sheet.dart';
import '../settings/settings_screen.dart';
import '../today/today_screen.dart';
import '../trackers/trackers_screen.dart';
import 'shell_metrics.dart';
import 'widgets/add_button.dart';
import 'widgets/avatar_button.dart';
import 'widgets/shell_tab_bar.dart';
import 'widgets/shell_tab_view.dart';
import 'widgets/wordmark.dart';

/// The tabs of the bottom bar, left to right.
enum ShellTab {
  /// The current logical day.
  today,

  /// The user's trackers.
  trackers,

  /// Charts and adherence.
  analytics,

  /// The settings.
  settings,
}

/// The frame of the app: the glass top bar, the current tab's screen and the
/// glass bottom bar with the add button in its cradle.
///
/// Screens fill the whole frame and scroll under both bars;
/// [ShellMetrics.scrollPadding] keeps their content clear at rest. The shell
/// listens to their scrolling and switches a bar's backdrop filter off while
/// nothing lies beneath it.
class AppShell extends StatefulWidget {
  /// Creates the shell, open on Today.
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  ShellTab _tab = ShellTab.today;

  /// What lies under the bars, for each tab.
  final Map<ShellTab, ValueNotifier<_Beneath>> _beneath = <ShellTab, ValueNotifier<_Beneath>>{
    for (final tab in ShellTab.values) tab: ValueNotifier<_Beneath>((top: false, bottom: false)),
  };

  final Map<ShellTab, ScrollController> _scroll = <ShellTab, ScrollController>{
    for (final tab in ShellTab.values) tab: ScrollController(debugLabel: tab.name),
  };

  @override
  void dispose() {
    for (final notifier in _beneath.values) {
      notifier.dispose();
    }
    for (final controller in _scroll.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _select(ShellTab tab) {
    if (tab == _tab) {
      _scrollToTop(tab);
    } else {
      setState(() => _tab = tab);
    }
  }

  /// Tapping the current tab again returns its screen to the top.
  void _scrollToTop(ShellTab tab) {
    final policy = MotionPolicy.of(context);
    for (final position in _scroll[tab]!.positions) {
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
    final tab = ShellTab.values[index];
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
            ShellTab.trackers => const TrackersScreen(),
            ShellTab.analytics => const AnalyticsScreen(),
            ShellTab.settings => const SettingsScreen(),
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final safe = MediaQuery.viewPaddingOf(context);
    return PopScope(
      // Back returns to Today first, and leaves the app from there.
      canPop: _tab == ShellTab.today,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _tab = ShellTab.today);
      },
      child: Scaffold(
        backgroundColor: AppColors.black,
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: <Widget>[
            Positioned.fill(
              child: ShellTabView(
                index: _tab.index,
                count: ShellTab.values.length,
                builder: _screen,
              ),
            ),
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
                    trailing: AvatarButton(onPressed: () => _select(ShellTab.settings)),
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
                    labels: <String>[
                      l10n.tabToday,
                      l10n.tabTrackers,
                      l10n.tabAnalytics,
                      l10n.tabSettings,
                    ],
                    selected: _tab.index,
                    onSelected: (index) => _select(ShellTab.values[index]),
                  ),
                ),
              ),
            ),
          ],
        ),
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
