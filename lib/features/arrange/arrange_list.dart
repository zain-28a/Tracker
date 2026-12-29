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

/// The edit mode of a screen made of sections: each stands as one short tile
/// that can be dragged to another place, hidden and shown again.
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
  });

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
        const SizedBox(height: AppSpacing.xs),
        Text(l10n.arrangeHint, style: AppText.caption),
        const SizedBox(height: AppSpacing.md),
        _Draggables<T>(items: shown, label: label, onReorder: reorder, onHide: toggle),
        if (hidden.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.arrangeHidden, style: AppText.caption),
          const SizedBox(height: AppSpacing.sm),
          for (final section in hidden)
            Padding(
              key: ValueKey<T>(section),
              padding: const EdgeInsets.only(bottom: _Draggables.gap),
              child: _Tile(name: label(section), hidden: true, onToggle: () => toggle(section)),
            ),
        ],
      ],
    );
  }
}

/// The shown sections, lifted and moved by the finger. The others make room on
/// springs.
class _Draggables<T extends Enum> extends StatefulWidget {
  const _Draggables({
    required this.items,
    required this.label,
    required this.onReorder,
    required this.onHide,
  });

  final List<T> items;
  final String Function(T) label;
  final ValueChanged<List<T>> onReorder;
  final ValueChanged<T> onHide;

  static const double height = 58;
  static const double gap = 8;
  static const double extent = height + gap;

  @override
  State<_Draggables<T>> createState() => _DraggablesState<T>();
}

class _DraggablesState<T extends Enum> extends State<_Draggables<T>> with TickerProviderStateMixin {
  /// Where each tile stands, in pixels from the top.
  final Map<T, SpringController> _places = <T, SpringController>{};
  late final SpringController _lift = SpringController(vsync: this, spring: AppSprings.release);
  late List<T> _order = <T>[...widget.items];
  T? _held;
  double _grabbed = 0;

  SpringController _place(T item) => _places[item] ??= SpringController(
    vsync: this,
    value: _order.indexOf(item) * _Draggables.extent,
    tolerance: const Tolerance(distance: 0.3, velocity: 1),
  );

  MotionPolicy get _policy => MotionPolicy.of(context);

  void _settle() {
    for (final (i, item) in _order.indexed) {
      if (item == _held) continue;
      final target = i * _Draggables.extent;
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
    setState(() => _held = item);
    _lift.animateTo(1, policy: _policy);
  }

  void _move(T item, double travelled) {
    if (_held != item) return;
    final limit = (_order.length - 1) * _Draggables.extent;
    final top = (_grabbed + travelled).clamp(-12.0, limit + 12);
    _place(item).jumpTo(top);
    final slot = (top / _Draggables.extent).round().clamp(0, _order.length - 1);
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
    setState(() => _held = null);
    _lift.animateTo(0, policy: _policy);
    _settle();
    widget.onReorder(_order);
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
  void didUpdateWidget(_Draggables<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_held != null && !widget.items.contains(_held)) _held = null;
    if (_held == null) _order = <T>[...widget.items];
    _places.removeWhere((item, place) {
      if (widget.items.contains(item)) return false;
      place.dispose();
      return true;
    });
    _settle();
  }

  @override
  void dispose() {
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
      height: _order.length * _Draggables.extent,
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
                  height: _Draggables.height,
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
                  onToggle: () => widget.onHide(item),
                  onStart: () => _start(item),
                  onMove: (travelled) => _move(item, travelled),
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
    required this.onToggle,
    this.hidden = false,
    this.held = false,
    this.onStart,
    this.onMove,
    this.onEnd,
  });

  final String name;
  final bool hidden;
  final bool held;
  final VoidCallback onToggle;
  final VoidCallback? onStart;
  final ValueChanged<double>? onMove;
  final VoidCallback? onEnd;

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  double _travelled = 0;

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
                widget.onMove!(_travelled += details.primaryDelta ?? 0),
            onVerticalDragEnd: (_) => widget.onEnd!(),
            onVerticalDragCancel: widget.onEnd,
            child: const SizedBox(
              width: 48,
              height: _Draggables.height,
              child: Icon(Icons.drag_indicator_rounded, size: 20, color: AppColors.muted),
            ),
          )
        else
          const SizedBox(width: AppSpacing.tilePadding),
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
        onLongPressStart: (_) => widget.onStart!(),
        onLongPressMoveUpdate: (details) => widget.onMove!(details.offsetFromOrigin.dy),
        onLongPressEnd: (_) => widget.onEnd!(),
        onLongPressCancel: () {
          if (widget.held) widget.onEnd!();
        },
        child: body,
      );
    }
    return SizedBox(
      height: _Draggables.height,
      child: DepthTile(
        hero: widget.held,
        radius: AppRadii.field,
        padding: EdgeInsets.zero,
        child: body,
      ),
    );
  }
}
