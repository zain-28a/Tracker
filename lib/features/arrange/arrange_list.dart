import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';
import '../trackers/library/edge_scroller.dart';

/// The edit mode of a screen made of sections: each stands as one short tile
/// that can be dragged to another place, hidden and shown again. A screen with
/// something else to order, such as Today's trackers, adds [tabs] and [other].
///
/// A tile is taken by its handle at once, or anywhere else after a long
/// press, so that the page still scrolls under a finger that only moves.
class ArrangeList<T extends Enum> extends StatelessWidget {
  /// Creates the list over [sections], given in their default order.
  const ArrangeList({
    super.key,
    required this.sections,
    required this.label,
    required this.layout,
    required this.onChanged,
    required this.onDone,
    this.tabs,
    this.other,
  });

  /// Switches between the sections and [other].
  final Widget? tabs;

  /// Shown in place of the sections, when not `null`.
  final Widget? other;

  /// Every section of the screen.
  final List<T> sections;

  /// The name of a section.
  final String Function(T section) label;

  /// The arrangement as it stands.
  final SectionLayout layout;

  /// Takes a new arrangement.
  final ValueChanged<SectionLayout> onChanged;

  /// Leaves edit mode.
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final all = layout.arrange(sections);
    final shown = layout.shown(sections);
    final hidden = <T>[
      for (final section in all)
        if (layout.hidden.contains(section.name)) section,
    ];

    /// The shown ones in [next], each hidden one staying after its neighbour.
    void reorder(List<T> next) {
      final merged = <T>[...next];
      for (final (i, section) in all.indexed) {
        if (merged.contains(section)) continue;
        merged.insert(i == 0 ? 0 : merged.indexOf(all[i - 1]) + 1, section);
      }
      onChanged(
        SectionLayout(order: <String>[for (final s in merged) s.name], hidden: layout.hidden),
      );
    }

    void toggle(T section) {
      final next = <String>{...layout.hidden};
      final wasHidden = next.remove(section.name);
      if (!wasHidden) next.add(section.name);
      FeedbackScope.of(context).play(wasHidden ? FeedbackToken.toggleOn : FeedbackToken.toggleOff);
      onChanged(SectionLayout(order: <String>[for (final s in all) s.name], hidden: next));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(l10n.arrangeTitle, style: AppText.heading)),
            PrimaryButton.compact(label: l10n.arrangeDone, onPressed: onDone),
          ],
        ),
        if (tabs case final tabs?) ...<Widget>[const SizedBox(height: AppSpacing.sm), tabs],
        const SizedBox(height: AppSpacing.xs),
        if (other case final other?)
          other
        else ...<Widget>[
          Text(l10n.arrangeHint, style: AppText.caption),
          const SizedBox(height: AppSpacing.md),
          ArrangeRows<T>(items: shown, label: label, onReorder: reorder, onHide: toggle),
        ],
        if (other == null && hidden.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.arrangeHidden, style: AppText.caption),
          const SizedBox(height: AppSpacing.sm),
          for (final section in hidden)
            Padding(
              key: ValueKey<T>(section),
              padding: const EdgeInsets.only(bottom: ArrangeRows.gap),
              child: _Tile(name: label(section), hidden: true, onToggle: () => toggle(section)),
            ),
        ],
      ],
    );
  }
}

/// Short tiles lifted and moved by the finger. The others make room on
/// springs, and the page scrolls when one is held near an edge.
class ArrangeRows<T extends Object> extends StatefulWidget {
  /// Creates the tiles of [items], in their order.
  const ArrangeRows({
    super.key,
    required this.items,
    required this.label,
    required this.onReorder,
    this.onHide,
    this.leading,
    this.scrollInsets = EdgeInsets.zero,
  });

  /// What is ordered.
  final List<T> items;

  /// The name of an item.
  final String Function(T item) label;

  /// Takes the new order, as the finger lets go.
  final ValueChanged<List<T>> onReorder;

  /// Hides an item; no eye without it.
  final ValueChanged<T>? onHide;

  /// A sign before the name.
  final Widget Function(T item)? leading;

  /// The parts of the screen that bars cover.
  final EdgeInsets scrollInsets;

  /// The height of a tile.
  static const double height = 58;

  /// The room between two.
  static const double gap = 8;

  /// From one tile to the next.
  static const double extent = height + gap;

  @override
  State<ArrangeRows<T>> createState() => _ArrangeRowsState<T>();
}

class _ArrangeRowsState<T extends Object> extends State<ArrangeRows<T>>
    with TickerProviderStateMixin {
  late final EdgeScroller _scroller = EdgeScroller(
    vsync: this,
    scrollable: () => Scrollable.maybeOf(context),
    insets: () => widget.scrollInsets,
  );

  /// The page under a held tile, and how far it had scrolled then.
  ScrollPosition? _page;
  double _pageFrom = 0;
  double _travelled = 0;

  /// Where each tile stands, in pixels from the top.
  final Map<T, SpringController> _places = <T, SpringController>{};
  late final SpringController _lift = SpringController(vsync: this, spring: AppSprings.release);
  late List<T> _order = <T>[...widget.items];
  T? _held;
  double _grabbed = 0;

  SpringController _place(T item) => _places[item] ??= SpringController(
    vsync: this,
    value: _order.indexOf(item) * ArrangeRows.extent,
    tolerance: const Tolerance(distance: 0.3, velocity: 1),
  );

  MotionPolicy get _policy => MotionPolicy.of(context);

  void _settle() {
    for (final (i, item) in _order.indexed) {
      if (item == _held) continue;
      final target = i * ArrangeRows.extent;
      final place = _place(item);
      if (place.target != target) {
        place.animateTo(target, spring: AppSprings.snappy, policy: _policy);
      }
    }
  }

  void _start(T item) {
    if (_held != null) return;
    FeedbackScope.of(context).play(FeedbackToken.dragStart);
    final place = _place(item)..stop();
    _grabbed = place.value;
    _travelled = 0;
    _page = Scrollable.maybeOf(context)?.position?..addListener(_follow);
    _pageFrom = _page?.pixels ?? 0;
    setState(() => _held = item);
    _lift.animateTo(1, policy: _policy);
  }

  void _move(T item, double travelled, Offset finger) {
    if (_held != item) return;
    _travelled = travelled;
    _scroller.follow(finger);
    _follow();
  }

  /// Puts the held tile under the finger, also while the page scrolls.
  void _follow() {
    final item = _held;
    if (item == null || !mounted) return;
    final limit = (_order.length - 1) * ArrangeRows.extent;
    final scrolled = (_page?.pixels ?? 0) - _pageFrom;
    final top = (_grabbed + _travelled + scrolled).clamp(-12.0, limit + 12);
    _place(item).jumpTo(top);
    final slot = (top / ArrangeRows.extent).round().clamp(0, _order.length - 1);
    if (slot == _order.indexOf(item)) return;
    FeedbackScope.of(context).play(FeedbackToken.dragSnap);
    setState(() {
      _order
        ..remove(item)
        ..insert(slot, item);
    });
    _settle();
  }

  void _end(T item) {
    if (_held != item) return;
    FeedbackScope.of(context).play(FeedbackToken.dragDrop);
    _letGo();
    setState(() => _held = null);
    _lift.animateTo(0, policy: _policy);
    _settle();
    widget.onReorder(_order);
  }

  void _letGo() {
    _scroller.stop();
    _page?.removeListener(_follow);
    _page = null;
  }

  /// The way for a screen reader and a keyboard.
  void _step(T item, int by) {
    final from = _order.indexOf(item);
    final to = from + by;
    if (to < 0 || to >= _order.length) return;
    setState(() {
      _order
        ..removeAt(from)
        ..insert(to, item);
    });
    _settle();
    widget.onReorder(_order);
  }

  @override
  void didUpdateWidget(ArrangeRows<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_held != null && !widget.items.contains(_held)) {
      _letGo();
      _held = null;
    }
    // A rebuild with the same items keeps a drop that is still being stored.
    if (_held == null && !listEquals(oldWidget.items, widget.items)) {
      _order = <T>[...widget.items];
    }
    _places.removeWhere((item, place) {
      if (widget.items.contains(item)) return false;
      place.dispose();
      return true;
    });
    _settle();
  }

  @override
  void dispose() {
    _letGo();
    _scroller.dispose();
    for (final place in _places.values) {
      place.dispose();
    }
    _lift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The held tile is painted last, above the others. Keys keep each one's
    // gesture alive through that.
    final painted = <T>[
      for (final item in _order)
        if (item != _held) item,
      ?_held,
    ];
    return SizedBox(
      height: _order.length * ArrangeRows.extent,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          for (final item in painted)
            AnimatedBuilder(
              key: ValueKey<T>(item),
              animation: Listenable.merge(<Listenable>[_place(item), _lift]),
              builder: (context, child) {
                final lift = item == _held ? _lift.value : 0.0;
                return Positioned(
                  left: 0,
                  right: 0,
                  top: _place(item).value,
                  height: ArrangeRows.height,
                  child: Transform.scale(
                    scale: _policy.allowsSpatial ? 1 + 0.03 * lift : 1,
                    child: child,
                  ),
                );
              },
              child: Semantics(
                customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
                  CustomSemanticsAction(label: l10n.arrangeMoveUp): () => _step(item, -1),
                  CustomSemanticsAction(label: l10n.arrangeMoveDown): () => _step(item, 1),
                },
                child: _Tile(
                  name: widget.label(item),
                  held: item == _held,
                  leading: widget.leading?.call(item),
                  onToggle: widget.onHide == null ? null : () => widget.onHide!(item),
                  onStart: () => _start(item),
                  onMove: (travelled, finger) => _move(item, travelled, finger),
                  onEnd: () => _end(item),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Tile extends StatefulWidget {
  const _Tile({
    required this.name,
    this.onToggle,
    this.leading,
    this.hidden = false,
    this.held = false,
    this.onStart,
    this.onMove,
    this.onEnd,
  });

  final String name;
  final bool hidden;
  final bool held;
  final VoidCallback? onToggle;
  final Widget? leading;
  final VoidCallback? onStart;
  final void Function(double travelled, Offset finger)? onMove;
  final VoidCallback? onEnd;

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  double _travelled = 0;
  Offset _from = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draggable = widget.onStart != null;
    Widget body = Row(
      children: <Widget>[
        if (draggable)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragStart: (_) {
              _travelled = 0;
              widget.onStart!();
            },
            onVerticalDragUpdate: (details) =>
                widget.onMove!(_travelled += details.primaryDelta ?? 0, details.globalPosition),
            onVerticalDragEnd: (_) => widget.onEnd!(),
            onVerticalDragCancel: widget.onEnd,
            child: const SizedBox(
              width: 48,
              height: ArrangeRows.height,
              child: Icon(Icons.drag_indicator_rounded, size: 20, color: AppColors.muted),
            ),
          )
        else
          const SizedBox(width: AppSpacing.tilePadding),
        if (widget.leading case final leading?) ...<Widget>[
          leading,
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(
          child: Text(
            widget.name,
            style: AppText.rowTitle.copyWith(
              color: widget.hidden ? AppColors.muted : AppColors.ink,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (widget.onToggle != null)
          IconCircleButton(
            icon: Icon(
              widget.hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              size: 19,
              color: widget.hidden ? AppColors.muted : AppColors.ink,
            ),
            semanticLabel: widget.hidden
                ? l10n.arrangeShow(widget.name)
                : l10n.arrangeHide(widget.name),
            tone: CircleTone.plain,
            // The toggle plays its own token.
            feedback: null,
            onPressed: widget.onToggle,
          ),
        const SizedBox(width: AppSpacing.xs),
      ],
    );
    if (draggable) {
      body = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPressStart: (details) {
          _from = details.globalPosition;
          widget.onStart!();
        },
        onLongPressMoveUpdate: (details) =>
            widget.onMove!(details.globalPosition.dy - _from.dy, details.globalPosition),
        onLongPressEnd: (_) => widget.onEnd!(),
        onLongPressCancel: () {
          if (widget.held) widget.onEnd!();
        },
        child: body,
      );
    }
    return SizedBox(
      height: ArrangeRows.height,
      child: DepthTile(
        hero: widget.held,
        radius: AppRadii.field,
        padding: EdgeInsets.zero,
        child: body,
      ),
    );
  }
}
