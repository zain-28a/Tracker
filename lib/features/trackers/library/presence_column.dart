import 'package:flutter/widgets.dart';

import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/spring_controller.dart';

/// A column whose keyed children open their own space when they arrive and
/// close it when they leave.
///
/// A child that comes back while it is still leaving turns round where it
/// is. Children shown at the first build do not animate.
class PresenceColumn extends StatefulWidget {
  /// Creates the column. Every child needs a key.
  const PresenceColumn({super.key, required this.children, this.still = const <Key>{}});

  /// The children, top to bottom.
  final List<Widget> children;

  /// Children that arrive and leave without a motion of their own, because
  /// something else (a drag) already moves them.
  final Set<Key> still;

  @override
  State<PresenceColumn> createState() => _PresenceColumnState();
}

class _Entry {
  _Entry(this.child, this.presence);

  Widget child;
  final SpringController presence;
  bool leaving = false;
}

class _PresenceColumnState extends State<PresenceColumn> with TickerProviderStateMixin {
  late List<_Entry> _entries = <_Entry>[
    for (final child in widget.children) _Entry(child, SpringController(vsync: this, value: 1)),
  ];

  @override
  void didUpdateWidget(PresenceColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    final policy = MotionPolicy.of(context);
    final motion = policy.allowsSpatial ? policy : MotionPolicy.minimal;
    final old = <Key, _Entry>{for (final entry in _entries) entry.child.key!: entry};
    final next = <_Entry>[];
    for (final child in widget.children) {
      final key = child.key!;
      var entry = old.remove(key);
      if (entry == null) {
        entry = _Entry(
          child,
          SpringController(vsync: this, value: widget.still.contains(key) ? 1 : 0),
        );
      } else {
        entry
          ..child = child
          ..leaving = false;
      }
      if (entry.presence.target != 1) {
        entry.presence.animateTo(1, spring: AppSprings.snappy, policy: motion);
      }
      next.add(entry);
    }
    // What is left over closes its gap where it was: after the nearest
    // earlier neighbour that is still here.
    _Entry? previous;
    for (final entry in _entries) {
      final key = entry.child.key!;
      if (old.containsKey(key)) {
        if (widget.still.contains(key) || policy.isMinimal || !policy.allowsSpatial) {
          _release(entry);
          continue;
        }
        if (!entry.leaving) _leave(entry, motion);
        next.insert(previous == null ? 0 : next.indexOf(previous) + 1, entry);
      }
      previous = entry;
    }
    _entries = next;
  }

  void _leave(_Entry entry, MotionPolicy motion) {
    entry
      ..leaving = true
      ..presence.addListener(() => _dropWhenGone(entry))
      ..presence.animateTo(0, spring: AppSprings.snappy, policy: motion);
  }

  void _dropWhenGone(_Entry entry) {
    if (!entry.leaving || entry.presence.value > 0.01 || !_entries.contains(entry)) return;
    setState(() => _entries.remove(entry));
    _release(entry);
  }

  /// Disposed after the frame: its builder may still be listening in this one.
  /// Stopped at once, because this state may be gone by then.
  void _release(_Entry entry) {
    entry.presence.stop();
    WidgetsBinding.instance.addPostFrameCallback((_) => entry.presence.dispose());
  }

  @override
  void dispose() {
    for (final entry in _entries) {
      entry.presence.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      for (final entry in _entries)
        IgnorePointer(
          key: entry.child.key,
          ignoring: entry.leaving,
          child: AnimatedBuilder(
            animation: entry.presence,
            child: entry.child,
            builder: (context, child) {
              final t = entry.presence.value.clamp(0.0, 1.0);
              return ClipRect(
                clipBehavior: t == 1 ? Clip.none : Clip.hardEdge,
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: t,
                  child: Opacity(opacity: t, child: child),
                ),
              );
            },
          ),
        ),
    ],
  );
}
