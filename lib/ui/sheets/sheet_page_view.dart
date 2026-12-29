import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../core/motion/app_curves.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import 'app_sheet.dart';
import 'sheet_scroll.dart';

/// Fades one content of a sheet in or out while it is being replaced. The one
/// on its way out takes no touches, focus or reader attention.
class SheetPageTransition extends StatelessWidget {
  /// Fades [child] with [swap], which runs from 0 to 1 once per replacement.
  const SheetPageTransition({
    super.key,
    required this.swap,
    required this.incoming,
    required this.child,
  });

  /// The progress of the replacement.
  final Animation<double> swap;

  /// Whether [child] is the new content.
  final bool incoming;

  /// The content.
  final Widget child;

  static final Animatable<double> _enter = CurveTween(curve: AppCurves.swapIn);
  static final Animatable<double> _leave = Tween<double>(
    begin: 1,
    end: 0,
  ).chain(CurveTween(curve: AppCurves.swapOut));

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !incoming,
    child: ExcludeFocus(
      excluding: !incoming,
      child: ExcludeSemantics(
        excluding: !incoming,
        child: FadeTransition(opacity: swap.drive(incoming ? _enter : _leave), child: child),
      ),
    ),
  );
}

/// Lays out one content of a sheet: the grabber and title, the body that
/// scrolls, and the pinned footer. Reports the height all of it wants.
class SheetPageView extends StatefulWidget {
  /// Creates the layout of [page].
  const SheetPageView({
    super.key,
    required this.page,
    required this.dragTarget,
    required this.bottomInset,
    required this.safeInset,
    this.onHeight,
  });

  /// The content.
  final AppSheetPage page;

  /// Receives the drags the body does not use.
  final SheetDragTarget dragTarget;

  /// The space to leave at the bottom now: the keyboard or the safe area.
  final double bottomInset;

  /// The safe area alone, which is what the reported height includes.
  final double safeInset;

  /// Called during layout with the wanted height, when it changes.
  final ValueChanged<double>? onHeight;

  @override
  State<SheetPageView> createState() => _SheetPageViewState();
}

enum _Part { header, body, footer }

class _SheetPageViewState extends State<SheetPageView> {
  late final SheetScrollController _scroll = SheetScrollController(widget.dragTarget);
  late final Map<_Part, double> _heights = <_Part, double>{
    // A body that scrolls by itself has no height to wait for.
    if (widget.page.ownScroll) _Part.body: 0,
  };

  void _measured(_Part part, double height) {
    if (_heights[part] == height) return;
    _heights[part] = height;
    if (_heights.length == _Part.values.length) _report();
  }

  void _report() {
    final total = _heights.values.reduce((a, b) => a + b);
    widget.onHeight?.call(total + widget.safeInset);
  }

  @override
  void didUpdateWidget(SheetPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.safeInset != widget.safeInset && _heights.length == _Part.values.length) {
      _report();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const side = EdgeInsets.symmetric(horizontal: AppSpacing.sheetPadding);
    final title = widget.page.title;
    final footer = widget.page.footer;
    return Padding(
      padding: EdgeInsets.only(bottom: widget.bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _MeasureHeight(
            onHeight: (h) => _measured(_Part.header, h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const _Grabber(),
                if (title != null)
                  Padding(
                    padding: side.copyWith(bottom: AppSpacing.md),
                    child: Semantics(header: true, child: Text(title, style: AppText.heading)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: widget.page.ownScroll
                ? PrimaryScrollController(
                    controller: _scroll,
                    child: Padding(
                      padding: side,
                      child: Builder(builder: widget.page.builder),
                    ),
                  )
                : SingleChildScrollView(
                    controller: _scroll,
                    physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                    child: _MeasureHeight(
                      onHeight: (h) => _measured(_Part.body, h),
                      child: Padding(
                        padding: side.copyWith(
                          bottom: footer == null ? AppSpacing.lg : AppSpacing.xs,
                        ),
                        child: Builder(builder: widget.page.builder),
                      ),
                    ),
                  ),
          ),
          _MeasureHeight(
            onHeight: (h) => _measured(_Part.footer, h),
            child: footer == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: side.copyWith(top: AppSpacing.sm, bottom: AppSpacing.lg),
                    child: Builder(builder: footer),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 26,
    child: Center(
      child: DecoratedBox(
        decoration: BoxDecoration(color: AppColors.grabber, borderRadius: AppRadii.pillBorder),
        child: SizedBox(width: 38, height: 5),
      ),
    ),
  );
}

/// Reports its child's height after each layout.
class _MeasureHeight extends SingleChildRenderObjectWidget {
  const _MeasureHeight({required this.onHeight, required super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasureHeight(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasureHeight renderObject) =>
      renderObject.onHeight = onHeight;
}

class _RenderMeasureHeight extends RenderProxyBox {
  _RenderMeasureHeight(this.onHeight);

  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    onHeight(math.max(0, size.height));
  }
}
