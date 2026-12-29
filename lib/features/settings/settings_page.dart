import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';
import '../../ui/glass/glass.dart';
import '../shell/shell_metrics.dart';
import 'settings_screen.dart';

/// The settings as a page of their own, with the way back in its glass bar.
class SettingsPage extends StatefulWidget {
  /// Creates the page.
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  /// Whether rows lie under the top bar; its glass rests while none do.
  final ValueNotifier<bool> _beneath = ValueNotifier<bool>(false);

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _beneath.value = notification.metrics.extentBefore > 0.5;
    }
    return false;
  }

  @override
  void dispose() {
    _beneath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.black,
    body: Stack(
      children: <Widget>[
        Positioned.fill(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: const SettingsScreen(),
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
        // The bar runs left to right in both languages, so back points left.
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
          child: Text(
            context.l10n.tabSettings,
            style: AppText.heading,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ],
  );
}
