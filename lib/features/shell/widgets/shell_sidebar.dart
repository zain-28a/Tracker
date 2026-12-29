import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';
import '../../tasks/timer/live_timer.dart';
import 'live_timer_pill.dart';
import 'wordmark.dart';

/// One place in the sidebar.
@immutable
class SidebarItem {
  /// Creates an item.
  const SidebarItem({
    required this.label,
    required this.selected,
    required this.onPressed,
    this.icon,
    this.isPart = false,
  });

  /// Its name.
  final String label;

  /// Its icon; the parts of a place have none.
  final IconData? icon;

  /// Whether it is on screen.
  final bool selected;

  /// Opens it.
  final VoidCallback onPressed;

  /// Whether it is a part of the item above, set in from it.
  final bool isPart;
}

/// The laptop's navigation, at the left in both languages: the name of the
/// app, the add button, the places, the live timer and the settings.
class ShellSidebar extends StatelessWidget {
  /// Creates the sidebar.
  const ShellSidebar({
    super.key,
    required this.items,
    required this.footer,
    required this.onAdd,
    required this.timer,
  });

  /// The places, top to bottom.
  final List<SidebarItem> items;

  /// The last item, at the bottom.
  final SidebarItem footer;

  /// Opens the add sheet.
  final VoidCallback onAdd;

  /// The live timer, shown above [footer] while there is one.
  final ValueListenable<LiveTimer?> timer;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(right: BorderSide(color: AppColors.hairline)),
    ),
    child: SafeArea(
      right: false,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xl),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - AppSpacing.xl * 2).clamp(0, double.infinity),
            ),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(left: AppSpacing.md),
                    child: Align(alignment: Alignment.centerLeft, child: Wordmark()),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  ReadingDirection(
                    child: PrimaryButton(
                      label: context.l10n.actionAdd,
                      icon: const GlyphIcon(Glyph.plus, size: 14, color: AppColors.onWhite),
                      onPressed: onAdd,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  for (final item in items) _Item(item),
                  const Spacer(),
                  const SizedBox(height: AppSpacing.lg),
                  ValueListenableBuilder<LiveTimer?>(
                    valueListenable: timer,
                    builder: (context, timer, _) => timer == null
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: LiveTimerPill(timer: timer, showName: true),
                          ),
                  ),
                  _Item(footer),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item(this.item);

  final SidebarItem item;

  @override
  Widget build(BuildContext context) {
    final style = AppText.weighted(
      item.isPart ? AppText.chip : AppText.rowTitle,
      item.selected ? FontWeight.w600 : FontWeight.w400,
    ).copyWith(color: item.selected ? AppColors.ink : AppColors.muted);
    return Pressable(
      onPressed: item.onPressed,
      selected: item.selected,
      semanticLabel: item.label,
      excludeSemantics: true,
      pressedScale: 0.985,
      borderRadius: AppRadii.tileInnerBorder,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: item.isPart ? 36 : AppSizes.minTouch),
        child: Row(
          children: <Widget>[
            const SizedBox(width: AppSpacing.md),
            SizedBox(
              width: 32,
              child: item.icon == null
                  ? null
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: Icon(item.icon, size: 20, color: style.color),
                    ),
            ),
            Expanded(
              child: Text(
                item.label,
                style: style,
                textDirection: directionOfText(item.label),
                textAlign: TextAlign.left,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
