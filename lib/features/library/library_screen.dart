import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../slots/notes_slot.dart';
import '../tasks/tasks_screen.dart';
import '../trackers/trackers_screen.dart';
import 'library_state.dart';

/// The Library tab: one of its parts at a time, each kept alive once opened.
class LibraryScreen extends StatefulWidget {
  /// Shows the part that [state] names.
  const LibraryScreen({super.key, required this.state});

  /// The open part.
  final LibraryState state;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  @override
  void initState() {
    super.initState();
    widget.state.addListener(_reportScroll);
  }

  @override
  void didUpdateWidget(LibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state == widget.state) return;
    oldWidget.state.removeListener(_reportScroll);
    widget.state.addListener(_reportScroll);
  }

  @override
  void dispose() {
    widget.state.removeListener(_reportScroll);
    super.dispose();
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
    final section = LibrarySection.values[index];
    return PrimaryScrollController(
      controller: widget.state.scrollOf(section),
      automaticallyInheritForPlatforms: TargetPlatform.values.toSet(),
      child: switch (section) {
        LibrarySection.trackers => const TrackersScreen(),
        LibrarySection.tasks => const TasksScreen(),
        LibrarySection.notes => notesSlot.library!(context),
      },
    );
  }

  @override
  Widget build(BuildContext context) => LibraryScope(
    state: widget.state,
    child: ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) => _SideBySide(index: widget.state.section.index, builder: _part),
    ),
  );
}

/// Parts that stand side by side and slide past when another is chosen by a
/// tap on its name. There is no swipe here: a swipe belongs to the rows and to
/// the tabs of the app. A part is built on its first visit and then kept.
class _SideBySide extends StatefulWidget {
  const _SideBySide({required this.index, required this.builder});

  final int index;
  final IndexedWidgetBuilder builder;

  @override
  State<_SideBySide> createState() => _SideBySideState();
}

class _SideBySideState extends State<_SideBySide> with SingleTickerProviderStateMixin {
  /// The place in view, in parts.
  late final SpringController _place = SpringController(
    vsync: this,
    value: widget.index.toDouble(),
    spring: AppSprings.withoutBounce(AppSprings.snappy),
  );
  late final Set<int> _visited = <int>{widget.index};

  @override
  void didUpdateWidget(_SideBySide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    _visited.add(widget.index);
    if (MotionPolicy.of(context).allowsSpatial) {
      _place.animateTo(widget.index.toDouble());
    } else {
      _place.jumpTo(widget.index.toDouble());
    }
  }

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          for (final i in _visited.toList()..sort())
            AnimatedBuilder(
              key: ValueKey<int>(i),
              animation: _place,
              child: RepaintBoundary(child: widget.builder(context, i)),
              builder: (context, child) {
                final chosen = i == widget.index;
                // A spring stops within a hair of its target; land on it.
                final at = _place.isAnimating ? _place.value : _place.target;
                final away = i - at;
                return Offstage(
                  offstage: !chosen && away.abs() >= 1,
                  child: TickerMode(
                    enabled: chosen,
                    child: ExcludeFocus(
                      excluding: !chosen,
                      child: ExcludeSemantics(
                        excluding: !chosen,
                        child: IgnorePointer(
                          ignoring: !chosen,
                          child: Transform.translate(
                            offset: Offset(away * constraints.maxWidth, 0),
                            child: child,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    ),
  );
}
