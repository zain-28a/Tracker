import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../app/push_page.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/pressable.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';
import '../settings/settings_page.dart';
import '../shell/shell_scope.dart';
import 'library_state.dart';

/// The names of the parts of the Library, set as the title of the page: the
/// open one in white, the others waiting beside it. They follow the reading
/// direction, as any line of text does. At the end stands the way to the
/// settings.
///
/// Outside the Library, [only] stands alone as a plain title.
class LibraryTabs extends StatelessWidget {
  /// Creates the title of the part [only].
  const LibraryTabs({super.key, required this.only});

  /// The part this title belongs to.
  final LibrarySection only;

  static final TextStyle _style = AppText.title.copyWith(fontSize: 26);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = LibraryScope.maybeOf(context);
    if (state == null) {
      return Semantics(header: true, child: Text(only.label(l10n), style: _style, maxLines: 1));
    }
    final names = Align(
      alignment: AlignmentDirectional.centerStart,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final section in LibrarySection.available())
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.lg + AppSpacing.xs),
                child: Pressable(
                  onPressed: section == only ? null : () => state.section = section,
                  selected: section == only,
                  semanticLabel: section.label(l10n),
                  excludeSemantics: true,
                  borderRadius: AppRadii.tileInnerBorder,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        section.label(l10n),
                        style: section == only ? _style : _style.copyWith(color: AppColors.faint),
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    // Beside the sidebar the settings have their place there.
    if (ShellScope.maybeOf(context)?.hasSidebar ?? false) return names;
    return Row(
      children: <Widget>[
        Expanded(child: names),
        IconCircleButton(
          icon: const Icon(Icons.settings_outlined, size: 19, color: AppColors.ink),
          semanticLabel: l10n.shellOpenSettings,
          onPressed: () => openSettings(context),
        ),
      ],
    );
  }
}

/// Opens the settings as a page of their own.
void openSettings(BuildContext context) =>
    unawaited(pushPage<void>(Navigator.of(context), (_) => const SettingsPage()));
