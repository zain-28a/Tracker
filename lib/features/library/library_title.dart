import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/push_page.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../settings/settings_page.dart';
import 'library_state.dart';

/// The first line of a part of the Library. The slab above it names the part
/// already, so inside the Library it is nothing; a part shown on its own has
/// its plain title here.
class LibraryTitle extends StatelessWidget {
  /// Creates the title of [section].
  const LibraryTitle(this.section, {super.key});

  /// The part this title belongs to.
  final LibrarySection section;

  static final TextStyle _style = AppText.title.copyWith(fontSize: 26);

  @override
  Widget build(BuildContext context) => LibraryScope.maybeOf(context) != null
      ? const SizedBox(width: double.infinity)
      : Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Semantics(
            header: true,
            child: Text(section.label(context.l10n), style: _style, maxLines: 1),
          ),
        );
}

/// Opens the settings as a page of their own.
void openSettings(BuildContext context) =>
    unawaited(pushPage<void>(Navigator.of(context), (_) => const SettingsPage()));
