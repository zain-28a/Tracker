import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/direction.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/glass/glass_bars.dart';
import '../../shell/shell_metrics.dart';
import 'deleted_items.dart';
import 'deleted_row.dart';

/// The trackers, categories and entries deleted in the last 30 days, each
/// with a way back.
class RecentlyDeletedScreen extends StatefulWidget {
  /// Creates the screen.
  const RecentlyDeletedScreen({super.key});

  @override
  State<RecentlyDeletedScreen> createState() => _RecentlyDeletedScreenState();
}

class _RecentlyDeletedScreenState extends State<RecentlyDeletedScreen> {
  static const int _page = 40;
  static const double _maxWidth = 560;

  late final DeletedItemsController _deleted = DeletedItemsController(AppScope.of(context));
  int _shown = _page;

  /// Whether rows lie under the top bar; its glass rests while none do.
  final ValueNotifier<bool> _beneath = ValueNotifier<bool>(false);

  bool _onScroll(ScrollMetrics metrics) {
    _beneath.value = metrics.extentBefore > 0.5;
    return false;
  }

  @override
  void dispose() {
    _beneath.dispose();
    _deleted.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.black,
    child: Stack(
      children: <Widget>[
        Positioned.fill(
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: (notification) => _onScroll(notification.metrics),
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) => _onScroll(notification.metrics),
              child: ListenableBuilder(
                listenable: _deleted,
                builder: (context, _) => _body(context),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: ShellMetrics.contentMaxWidth),
              child: ValueListenableBuilder<bool>(
                valueListenable: _beneath,
                builder: (context, beneath, title) =>
                    GlassTopBar(contentUnderneath: beneath, leading: title),
                child: _title(context),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _title(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      IconCircleButton(
        // The bar runs left to right in both languages, so back always points
        // left.
        icon: const RotatedBox(
          quarterTurns: 2,
          child: GeometryLtr(child: GlyphIcon(Glyph.chevron, size: 16)),
        ),
        semanticLabel: context.l10n.actionBack,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      const SizedBox(width: AppSpacing.sm),
      Flexible(
        child: Semantics(
          header: true,
          child: ReadingDirection(
            child: Text(
              context.l10n.settingsDeleted,
              style: AppText.heading,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    ],
  );

  Widget _body(BuildContext context) {
    // Local storage answers within a frame or two: no spinner, no flash.
    if (!_deleted.isReady) return const SizedBox.expand();
    final l10n = context.l10n;
    final items = _deleted.items;
    final hidden = _deleted.hiddenEntries;
    final top = GlassTopBar.heightOf(context) + AppSpacing.lg;
    if (items.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: top),
        child: Center(child: EmptyState(message: l10n.settingsDeletedEmpty)),
      );
    }
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        top,
        AppSpacing.screenMargin,
        MediaQuery.viewPaddingOf(context).bottom + AppSpacing.xxl,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              GroupedList(
                footer: hidden > 0 ? l10n.settingsDeletedHidden(hidden) : null,
                children: <Widget>[
                  for (final item in items.take(_shown))
                    DeletedRow(
                      key: ValueKey<String>(item.record.id),
                      item: item,
                      controller: _deleted,
                    ),
                ],
              ),
              if (items.length > _shown) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                GhostButton(
                  label: l10n.settingsDeletedMore,
                  onPressed: () => setState(() => _shown = math.min(_shown + _page, items.length)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
