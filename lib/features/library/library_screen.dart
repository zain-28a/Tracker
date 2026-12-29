import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_metrics.dart';
import '../../ui/glass/glass.dart';
import '../shell/shell_scope.dart';
import '../shell/widgets/shell_pager.dart';
import '../slots/notes_slot.dart';
import '../tasks/tasks_screen.dart';
import '../trackers/trackers_screen.dart';
import 'library_state.dart';
import 'section_bar.dart';

/// The Library tab: its parts side by side, each kept alive once opened, under
/// the slab that names them (owner decision 63).
///
/// The bubble on the slab and the parts are moved by one controller, so what is
/// on the screen is always what the bubble is over. A swipe on the content is
/// not for the parts: it belongs to the rows and to the tabs of the app.
class LibraryScreen extends StatefulWidget {
  /// Shows the part that [state] names.
  const LibraryScreen({super.key, required this.state});

  /// The open part.
  final LibraryState state;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> with SingleTickerProviderStateMixin {
  late final List<LibrarySection> _sections = LibrarySection.available();
  late final ShellPagerController _pager = ShellPagerController(
    vsync: this,
    count: _sections.length,
    page: _sections.indexOf(widget.state.section),
    leaps: false,
  );

  /// The parts that are scrolled away from their top.
  final Set<int> _scrolled = <int>{};
  final ValueNotifier<bool> _underSlab = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_followState);
    _pager
      ..addListener(_readSlab)
      ..page.addListener(_followPager);
  }

  @override
  void dispose() {
    widget.state.removeListener(_followState);
    _pager.dispose();
    _underSlab.dispose();
    super.dispose();
  }

  void _followPager() => widget.state.section = _sections[_pager.page.value];

  void _followState() {
    final index = _sections.indexOf(widget.state.section);
    if (index != _pager.page.value) _pager.goTo(index, policy: MotionPolicy.of(context));
    _reportScroll();
  }

  void _readSlab() => _underSlab.value = _scrolled.any(_pager.isVisible);

  bool _readScroll(int index, ScrollMetrics metrics, int depth) {
    if (depth != 0 || metrics.axis != Axis.vertical) return false;
    metrics.extentBefore > 0.5 ? _scrolled.add(index) : _scrolled.remove(index);
    _readSlab();
    return false;
  }

  /// A part that was opened before comes back scrolled as it was, without a
  /// word about it. The bars must learn again what lies under them.
  void _reportScroll() => SchedulerBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final controller = widget.state.scrollOf(widget.state.section);
    if (!controller.hasClients) return;
    final position = controller.position;
    final target = position.context.notificationContext;
    if (target == null || !target.mounted) return;
    ScrollMetricsNotification(metrics: position.copyWith(), context: target).dispatch(target);
  });

  Widget _part(BuildContext context, int index) {
    final section = _sections[index];
    return PrimaryScrollController(
      controller: widget.state.scrollOf(section),
      automaticallyInheritForPlatforms: TargetPlatform.values.toSet(),
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (note) => _readScroll(index, note.metrics, note.depth),
        child: NotificationListener<ScrollNotification>(
          onNotification: (note) => _readScroll(index, note.metrics, note.depth),
          child: switch (section) {
            LibrarySection.trackers => const TrackersScreen(),
            LibrarySection.tasks => const TasksScreen(),
            LibrarySection.notes => notesSlot.library!(context),
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context);
    final bars = !(ShellScope.maybeOf(context)?.hasSidebar ?? false);
    final top = bars ? GlassTopBar.heightOf(context) + AppSpacing.sm : safe.top + AppSpacing.lg;
    return LibraryScope(
      state: widget.state,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ShellInset(
            top: SectionBar.height + (bars ? AppSpacing.sm : 0),
            child: ShellPager(controller: _pager, swipes: false, builder: _part),
          ),
          Positioned(
            top: top,
            left: safe.left + AppSpacing.screenMargin,
            right: safe.right + AppSpacing.screenMargin,
            child: ValueListenableBuilder<bool>(
              valueListenable: _underSlab,
              builder: (context, under, _) =>
                  SectionBar(sections: _sections, pager: _pager, contentUnderneath: under),
            ),
          ),
        ],
      ),
    );
  }
}
