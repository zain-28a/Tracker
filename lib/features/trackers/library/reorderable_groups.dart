import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../../core/feedback/feedback_service.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/spring_controller.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';
import 'edge_scroller.dart';
import 'presence_column.dart';
import 'reorder_geometry.dart';
import 'reorder_group.dart';
import 'reorder_parts.dart';
import 'reorder_proxy.dart';

export 'reorder_group.dart';

/// Grouped tiles whose rows can be picked up with a long press and dropped
/// anywhere in any group.
///
/// The row lifts under the finger, a gap of its height opens on a spring
/// wherever it would land, and the list scrolls when it is held near an edge.
/// `dragStart`, `dragSnap` and `dragDrop` play as it lifts, crosses a place
/// and lands. It must be inside a vertical scroll view.
///
/// [onMove] must change the [groups] at once (before storing anything), so
/// that the dropped row is in its new place in the very next frame. With no
/// [onMove] the rows stay put, but still open and close their space as they
/// come and go.
class ReorderableGroups extends StatefulWidget {
  /// Creates the groups.
  const ReorderableGroups({
    super.key,
    required this.groups,
    this.onMove,
    this.scrollInsets = EdgeInsets.zero,
  });

  /// The groups, top to bottom.
  final List<ReorderGroup> groups;

  /// Applies a drop.
  final RowDropCallback? onMove;

  /// The parts of the scroll view that bars cover: holding a row near them
  /// scrolls.
  final EdgeInsets scrollInsets;

  /// How long a row is held before it lifts.
  static const Duration liftDelay = Duration(milliseconds: 350);

  @override
  State<ReorderableGroups> createState() => _ReorderableGroupsState();
}

enum _Phase { idle, dragging, landing }

class _ReorderableGroupsState extends State<ReorderableGroups> with TickerProviderStateMixin {
  static const Tolerance _pixels = Tolerance(distance: 0.3, velocity: 5);

  final Map<String, BuildContext> _rows = <String, BuildContext>{};
  final Map<String, BuildContext> _bodies = <String, BuildContext>{};

  /// How far each gap between rows is open, by [_gapKey].
  final Map<String, SpringController> _gaps = <String, SpringController>{};

  /// How far the place the row was picked up from is still open.
  late final SpringController _home = SpringController(vsync: this);

  /// How far the dropped row's new place is open.
  late final SpringController _landing = SpringController(vsync: this, value: 1);

  /// The carried row's position, in this widget's coordinates.
  late final SpringController _x = SpringController(vsync: this, tolerance: _pixels);
  late final SpringController _y = SpringController(vsync: this, tolerance: _pixels)
    ..addListener(_checkLanded);
  late final SpringController _lift = SpringController(vsync: this);
  late final EdgeScroller _scroller = EdgeScroller(
    vsync: this,
    scrollable: () => Scrollable.maybeOf(context),
    insets: () => widget.scrollInsets,
  );

  _Phase _phase = _Phase.idle;
  ReorderItem? _item;
  double _height = 0;
  Offset _pointer = Offset.zero;
  Offset _start = Offset.zero;
  double _grab = 0;
  List<DropSlot> _slots = const <DropSlot>[];
  DropSlot? _slot;
  bool _landed = false;
  ScrollPosition? _position;
  MotionPolicy _policy = MotionPolicy.full;

  MotionPolicy get _spatial => _policy.allowsSpatial ? _policy : MotionPolicy.minimal;

  static String _gapKey(String groupId, String? beforeId) =>
      beforeId == null ? 'end:$groupId' : 'row:$beforeId';

  SpringController _gap(String key) =>
      _gaps.putIfAbsent(key, () => SpringController(vsync: this, spring: AppSprings.snappy));

  SpringController _gapOf(DropSlot slot) =>
      slot.isHome ? _home : _gap(_gapKey(slot.groupId, slot.beforeId));

  RenderBox get _box => context.findRenderObject()! as RenderBox;

  // Picking up.

  Drag? _startDrag(Offset pointer) {
    if (_phase == _Phase.dragging) return null;
    if (_phase == _Phase.landing) _finish();
    for (final group in widget.groups) {
      for (final item in group.items) {
        final row = _rows[item.id]?.findRenderObject();
        if (row is! RenderBox || !row.attached) continue;
        if (!(Offset.zero & row.size).contains(row.globalToLocal(pointer))) continue;
        _pickUp(group, item, row, pointer);
        return _RowDrag(this);
      }
    }
    return null;
  }

  void _pickUp(ReorderGroup from, ReorderItem item, RenderBox row, Offset pointer) {
    double topOf(BuildContext context) =>
        (context.findRenderObject()! as RenderBox).localToGlobal(Offset.zero, ancestor: _box).dy;
    double heightOf(String id) => (_rows[id]!.findRenderObject()! as RenderBox).size.height;

    _slots = dropSlots(
      <GroupMeasure>[
        for (final group in widget.groups)
          GroupMeasure(
            id: group.id,
            top: topOf(_bodies[group.id]!),
            rows: <({String id, double height})>[
              for (final row in group.items) (id: row.id, height: heightOf(row.id)),
            ],
          ),
      ],
      item.id,
      placeholderHeight: GroupPlaceholder.height,
    );
    final top = topOf(_rows[item.id]!);
    setState(() {
      _phase = _Phase.dragging;
      _item = item;
      _height = row.size.height;
      _slot = _slots.firstWhere((slot) => slot.isHome);
      _pointer = _start = pointer;
      _grab = _box.globalToLocal(pointer).dy - top;
    });
    _home.jumpTo(1);
    _x.jumpTo(0);
    _y.jumpTo(top);
    _lift.animateTo(1, spring: AppSprings.release, policy: _policy);
    _position = Scrollable.maybeOf(context)?.position?..addListener(_follow);
    FeedbackScope.of(context).play(FeedbackToken.dragStart);
  }

  // Carrying.

  void _moveTo(Offset pointer) {
    if (_phase != _Phase.dragging) return;
    _pointer = pointer;
    _follow();
    _scroller.follow(pointer);
  }

  void _follow() {
    if (_phase != _Phase.dragging || !mounted) return;
    _y.jumpTo(_box.globalToLocal(_pointer).dy - _grab);
    // Sideways it only leans after the finger: rows move up and down.
    _x.jumpTo(_policy.allowsSpatial ? (_pointer.dx - _start.dx) * 0.12 : 0);
    final next = nearestSlot(_slots, _y.value, _slot!);
    if (next == _slot) return;
    _gapOf(_slot!).animateTo(0, spring: AppSprings.snappy, policy: _spatial);
    _gapOf(next).animateTo(1, spring: AppSprings.snappy, policy: _spatial);
    _slot = next;
    FeedbackScope.of(context).play(FeedbackToken.dragSnap);
  }

  // Dropping.

  void _drop(double velocity) {
    if (_phase != _Phase.dragging) return;
    _stopCarrying();
    final item = _item!;
    final slot = _slot!;
    final gap = _gapOf(slot);
    final open = gap.value;
    if (!slot.isHome) {
      // The gap turns into the row's own place, and what is left of the old
      // place becomes an ordinary gap that goes on closing.
      gap.jumpTo(0);
      final home = _slots.firstWhere((s) => s.isHome);
      _gap(_gapKey(home.groupId, home.beforeId))
        ..jumpTo(_home.value)
        ..animateTo(0, spring: AppSprings.snappy, policy: _spatial);
      _home.jumpTo(0);
    }
    _landing
      ..jumpTo(open)
      ..animateTo(1, spring: AppSprings.snappy, policy: _spatial);
    setState(() {
      _phase = _Phase.landing;
      _landed = false;
    });
    if (!slot.isHome) widget.onMove?.call(item.id, slot.groupId, slot.beforeId);
    _lift.animateTo(0, spring: AppSprings.smooth, policy: _policy);
    _x.animateTo(0, spring: AppSprings.gesture, policy: _spatial);
    _y
        .animateTo(slot.top, spring: AppSprings.gesture, velocity: velocity, policy: _spatial)
        .whenCompleteOrCancel(_finishIfLanding);
    if (!_policy.allowsSpatial) _checkLanded();
  }

  void _checkLanded() {
    if (_phase != _Phase.landing || _landed || (_y.value - _slot!.top).abs() > 1) return;
    _landed = true;
    FeedbackScope.of(context).play(FeedbackToken.dragDrop);
  }

  void _finishIfLanding() {
    if (mounted && _phase == _Phase.landing && !_y.isAnimating) _finish();
  }

  void _finish() {
    if (!_landed) FeedbackScope.of(context).play(FeedbackToken.dragDrop);
    setState(_reset);
  }

  void _stopCarrying() {
    _scroller.stop();
    _position?.removeListener(_follow);
    _position = null;
  }

  void _reset() {
    _phase = _Phase.idle;
    _landed = true;
    _item = null;
    _slot = null;
    _slots = const <DropSlot>[];
    _home.jumpTo(0);
    _landing.jumpTo(1);
    _lift.jumpTo(0);
  }

  // Life cycle.

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _policy = MotionPolicy.of(context);
  }

  @override
  void didUpdateWidget(ReorderableGroups oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_phase != _Phase.dragging || _sameShape(oldWidget.groups, widget.groups)) return;
    // The list changed under the finger: what was measured no longer holds.
    _stopCarrying();
    for (final gap in _gaps.values) {
      gap.jumpTo(0);
    }
    _reset();
  }

  static bool _sameShape(List<ReorderGroup> a, List<ReorderGroup> b) {
    List<String> shape(List<ReorderGroup> groups) => <String>[
      for (final group in groups) ...<String>[
        'group:${group.id}',
        for (final item in group.items) item.id,
      ],
    ];
    return listEquals(shape(a), shape(b));
  }

  @override
  void dispose() {
    _stopCarrying();
    _scroller.dispose();
    for (final spring in <SpringController>[_home, _landing, _x, _y, _lift, ..._gaps.values]) {
      spring.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final still = <Key>{if (item != null) ValueKey<String>(item.id)};
    final content = Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        PresenceColumn(
          children: <Widget>[
            for (final group in widget.groups)
              KeyedSubtree(key: ValueKey<String>(group.id), child: _buildGroup(group, still)),
          ],
        ),
        if (item != null)
          Positioned.fill(
            child: ReorderProxy(x: _x, y: _y, lift: _lift, height: _height, child: item.lifted),
          ),
      ],
    );
    if (widget.onMove == null) return content;
    return RawGestureDetector(
      gestures: <Type, GestureRecognizerFactory>{
        DelayedMultiDragGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<DelayedMultiDragGestureRecognizer>(
              () => DelayedMultiDragGestureRecognizer(delay: ReorderableGroups.liftDelay),
              (recognizer) => recognizer.onStart = _startDrag,
            ),
      },
      excludeFromSemantics: true,
      child: content,
    );
  }

  Widget _buildGroup(ReorderGroup group, Set<Key> still) {
    final carried = _item?.id;
    // Rows that take part in the layout as usual.
    final settled = <String>[
      for (final item in group.items)
        if (item.id != carried) item.id,
    ];
    final holdsCarried = group.items.any((item) => item.id == carried);
    final end = _gap(_gapKey(group.id, null));
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg + AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (group.header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.tilePadding,
                0,
                AppSpacing.tilePadding,
                AppSpacing.sm,
              ),
              child: Semantics(header: true, child: Text(group.header!, style: AppText.caption)),
            ),
          DepthTile(
            padding: EdgeInsets.zero,
            clipContent: true,
            child: RegisteredContext(
              id: group.id,
              registry: _bodies,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  PresenceColumn(
                    still: still,
                    children: <Widget>[
                      for (final item in group.items)
                        Column(
                          key: ValueKey<String>(item.id),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _buildGap(_gap(_gapKey(group.id, item.id))),
                            _buildRow(item, isFirst: settled.isEmpty || item.id == settled.first),
                          ],
                        ),
                    ],
                  ),
                  _buildGap(end),
                  if (settled.isEmpty)
                    AnimatedBuilder(
                      animation: Listenable.merge(<Listenable>[end, _home, _landing]),
                      builder: (context, child) {
                        final own = !holdsCarried
                            ? 0.0
                            : _phase == _Phase.landing
                            ? _landing.value
                            : _home.value;
                        final open = (1 - end.value - own).clamp(0.0, 1.0);
                        return Align(
                          heightFactor: open,
                          child: Opacity(opacity: open, child: child),
                        );
                      },
                      child: GroupPlaceholder(group.placeholder),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGap(SpringController gap) => AnimatedBuilder(
    animation: gap,
    builder: (context, _) =>
        SizedBox(height: _phase == _Phase.idle ? 0 : _height * gap.value.clamp(0.0, 1.0)),
  );

  Widget _buildRow(ReorderItem item, {required bool isFirst}) {
    final carried = item.id == _item?.id;
    final space = _phase == _Phase.landing && !_slot!.isHome ? _landing : _home;
    return AnimatedBuilder(
      animation: carried ? space : kAlwaysCompleteAnimation,
      builder: (context, child) => Align(
        alignment: Alignment.topCenter,
        heightFactor: carried ? space.value.clamp(0.0, 1.0) : 1,
        child: Opacity(opacity: carried ? 0 : 1, child: child),
      ),
      child: RegisteredContext(
        id: item.id,
        registry: _rows,
        child: GroupPosition(isFirst: isFirst, child: item.child),
      ),
    );
  }
}

/// Connects the gesture recogniser to the state.
class _RowDrag extends Drag {
  _RowDrag(this._state);

  final _ReorderableGroupsState _state;

  @override
  void update(DragUpdateDetails details) => _state._moveTo(details.globalPosition);

  @override
  void end(DragEndDetails details) => _state._drop(details.velocity.pixelsPerSecond.dy);

  @override
  void cancel() => _state._drop(0);
}
