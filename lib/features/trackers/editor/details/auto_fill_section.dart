import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../../app/app_scope.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/models/models.dart';
import '../../../../ui/controls/controls.dart';
import '../../../auto_fill/auto_fill_notices.dart';
import '../../../auto_fill/auto_fill_state.dart';
import '../../../auto_fill/auto_filler.dart';
import '../editor_controller.dart';
import '../widgets/editor_section.dart';
import '../widgets/reveal.dart';

/// Links the tracker to the phone's screen time or the watch's sleep. Shown
/// when a field can hold them, on a device that has them.
class AutoFillSection extends StatefulWidget {
  /// Creates the section.
  const AutoFillSection({super.key, required this.controller});

  /// The editor's state.
  final EditorController controller;

  @override
  State<AutoFillSection> createState() => _AutoFillSectionState();
}

class _AutoFillSectionState extends State<AutoFillSection> {
  late final AutoFiller _filler = AppScope.of(context).autoFill;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _filler.start();
    });
  }

  void _turn(AutoFillSource source, bool on) {
    widget.controller.edit((t) => t.copyWith(autoFill: on ? source : null));
    if (on) unawaited(_filler.connect(source));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tracker = widget.controller.tracker;
    final offered = <AutoFillSource>[
      for (final source in AutoFillSource.values)
        if (tracker.fieldFor(source) != null)
          if (_filler.isSupported(source) || tracker.autoFill == source) source,
    ];
    final linked = offered.contains(tracker.autoFill) ? tracker.autoFill : null;
    return Reveal(
      child: offered.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              child: EditorSection(
                title: l10n.autoFillTitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (final (index, source) in offered.indexed)
                      GroupPosition(
                        isFirst: index == 0,
                        child: GroupedRow(
                          title: switch (source) {
                            AutoFillSource.screenTime => l10n.autoFillScreenTime,
                            AutoFillSource.sleep => l10n.autoFillSleep,
                          },
                          subtitle: switch (source) {
                            AutoFillSource.screenTime => l10n.autoFillScreenTimeHint,
                            AutoFillSource.sleep => l10n.autoFillSleepHint,
                          },
                          trailing: AppToggle(
                            value: linked == source,
                            semanticLabel: switch (source) {
                              AutoFillSource.screenTime => l10n.autoFillScreenTime,
                              AutoFillSource.sleep => l10n.autoFillSleep,
                            },
                            onChanged: (on) => _turn(source, on),
                          ),
                        ),
                      ),
                    Reveal(
                      child: linked == null
                          ? null
                          : Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.tilePadding,
                                AppSpacing.xs,
                                AppSpacing.tilePadding,
                                AppSpacing.md,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(autoFillPrivacy(l10n, linked), style: AppText.meta),
                                  const SizedBox(height: AppSpacing.md),
                                  AutoFillState(linked),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
