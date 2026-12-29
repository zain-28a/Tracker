import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/motion/pressable.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../depth/depth_tile.dart';
import '../depth/press_reaction.dart';
import 'glyphs.dart';
import 'progress_track.dart';

/// Rows on one tile, separated by hairlines that start after the leading dot.
///
/// The rows are usually [GroupedRow]s, bare or wrapped (in a swipe action,
/// for one): each finds out by itself whether it is the first.
class GroupedList extends StatelessWidget {
  /// Groups [children] on a tile.
  const GroupedList({super.key, required this.children, this.header, this.footer});

  /// The rows, top to bottom.
  final List<Widget> children;

  /// A quiet heading above the tile.
  final String? header;

  /// A quiet explanation below the tile.
  final String? footer;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    const inset = EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.tilePadding);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (header != null)
          Padding(
            padding: inset.add(const EdgeInsets.only(bottom: AppSpacing.sm)),
            child: Semantics(header: true, child: Text(header!, style: AppText.caption)),
          ),
        DepthTile(
          padding: EdgeInsets.zero,
          clipContent: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final (i, child) in children.indexed)
                GroupPosition(
                  key: child.key == null ? null : ValueKey<Key>(child.key!),
                  isFirst: i == 0,
                  child: child,
                ),
            ],
          ),
        ),
        if (footer != null)
          Padding(
            padding: inset.add(const EdgeInsets.only(top: AppSpacing.sm)),
            child: Text(footer!, style: AppText.meta),
          ),
      ],
    );
  }
}

/// Tells a [GroupedRow] where it sits in its group.
class GroupPosition extends InheritedWidget {
  /// Marks [child] as the first row or a later one.
  const GroupPosition({super.key, required this.isFirst, required super.child});

  /// Whether this is the first row, which has no separator above it.
  final bool isFirst;

  /// Whether the row at [context] is the first; true outside a group.
  static bool isFirstOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GroupPosition>()?.isFirst ?? true;

  @override
  bool updateShouldNotify(GroupPosition oldWidget) => isFirst != oldWidget.isFirst;
}

/// The progress shown under the text of a [GroupedRow].
@immutable
class RowProgress {
  /// Describes a track filled to [value], 0 to 1, in [color].
  const RowProgress({required this.value, required this.color});

  /// How full the track is.
  final double value;

  /// The tracker's colour.
  final Color color;
}

/// One row: a leading dot or icon, a title with an optional second line, and
/// a value or control at the end. Follows the reading direction.
class GroupedRow extends StatelessWidget {
  /// Creates a row.
  const GroupedRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.value,
    this.trailing,
    this.progress,
    this.showChevron = false,
    this.onPressed,
    this.onLongPress,
    this.semanticLabel,
    this.selected,
  });

  /// The name.
  final String title;

  /// A muted second line.
  final String? subtitle;

  /// A `ColorDot` or an icon.
  final Widget? leading;

  /// A figure at the end of the row. Wrap digits that must keep their order
  /// in Arabic with `AppFormat.ltr`.
  final String? value;

  /// A control at the end of the row, after [value].
  final Widget? trailing;

  /// A track under the text.
  final RowProgress? progress;

  /// Shows that the row opens another screen.
  final bool showChevron;

  /// Makes the row a button.
  final VoidCallback? onPressed;

  /// Opens a menu for the row.
  final VoidCallback? onLongPress;

  /// Replaces what assistive technology reads.
  final String? semanticLabel;

  /// Announces whether the row is the chosen one of several.
  final bool? selected;

  static const double _minHeight = 48;
  static const double _padding = 11;
  static const double _trailingPadding = 4;

  @override
  Widget build(BuildContext context) {
    if (onPressed == null && onLongPress == null) return _content(context);
    return PressReaction(
      builder: (context, press, onPressedChanged) => Pressable(
        onPressed: onPressed,
        onLongPress: onLongPress,
        // A row is wide: a deeper dip would pull its ends visibly inward.
        pressedScale: 0.985,
        semanticLabel: semanticLabel,
        selected: selected,
        excludeSemantics: semanticLabel != null,
        borderRadius: AppRadii.tileInnerBorder,
        onPressedChanged: onPressedChanged,
        child: CustomPaint(painter: RowLightPainter(press), child: _content(context)),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final line = Row(
      children: <Widget>[
        Expanded(
          child: Padding(
            // Two lines beside a control would otherwise touch the hairlines.
            // One line stays shorter than the control's target either way.
            padding: EdgeInsets.symmetric(
              vertical: trailing == null ? 0 : _padding - _trailingPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(title, style: AppText.rowTitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: AppText.meta,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ),
        if (value != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 190),
              child: Text(
                value!,
                style: AppText.figureRow,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        if (trailing != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.sm),
            child: trailing,
          ),
        if (showChevron)
          const Padding(
            padding: EdgeInsetsDirectional.only(start: 6),
            child: GlyphIcon(Glyph.chevron, size: 14, color: AppColors.faint, stroke: 1.8),
          ),
      ],
    );

    final track = progress;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding),
      child: Row(
        children: <Widget>[
          if (leading != null) ...<Widget>[
            // The mark stands beside the text, not beside text and track.
            Padding(
              padding: EdgeInsets.only(
                bottom: track == null ? 0 : AppSpacing.sm + AppSizes.progressTrack,
              ),
              child: leading,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: GroupPosition.isFirstOf(context)
                    ? null
                    : const Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _minHeight),
                child: Padding(
                  // A control brings its own 44 px target; no need to pad it twice.
                  padding: EdgeInsets.symmetric(
                    vertical: trailing == null ? _padding : _trailingPadding,
                  ),
                  child: track == null
                      ? line
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            line,
                            const SizedBox(height: AppSpacing.sm),
                            ProgressTrack(value: track.value, color: track.color),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row lights up a little while pressed.
class RowLightPainter extends CustomPainter {
  /// Creates the painter; [press] runs from 0 at rest to 1.
  const RowLightPainter(this.press) : super(repaint: press);

  /// How far the row is pressed.
  final ValueListenable<double> press;

  @override
  void paint(Canvas canvas, Size size) {
    final p = press.value.clamp(0.0, 1.0);
    if (p == 0) return;
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.ink.withValues(alpha: 0.05 * p));
  }

  @override
  bool shouldRepaint(RowLightPainter oldDelegate) => oldDelegate.press != press;
}
