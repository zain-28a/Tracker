import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../domain/models/models.dart';
import '../health/health_note.dart';
import '../health/health_text.dart';
import '../screen_time/screen_time_problem.dart';
import 'auto_filler.dart';

/// How a source stands on this device, in a sentence, with the button that
/// takes the next step and, after a failure, its kind.
class AutoFillState extends StatelessWidget {
  /// Describes [source].
  const AutoFillState(this.source, {super.key});

  /// The source.
  final AutoFillSource source;

  @override
  Widget build(BuildContext context) {
    final filler = AppScope.of(context).autoFill;
    return ListenableBuilder(
      listenable: filler,
      builder: (context, _) {
        final l10n = context.l10n;
        final isSleep = source == AutoFillSource.sleep;
        if (filler.errorOf(source) case final error?) {
          return HealthNote(
            l10n.autoFillFailed,
            detail: error,
            action: l10n.healthRetry,
            onAction: () => filler.connect(source),
          );
        }
        switch (filler.statusOf(source)) {
          case AutoFillStatus.unsupported:
            return HealthNote(l10n.autoFillElsewhere);
          case AutoFillStatus.off:
            return HealthNote(
              isSleep ? l10n.autoFillOffSleep : l10n.autoFillOffScreenTime,
              action: l10n.autoFillTurnReadingOn,
              onAction: () => filler.connect(source),
            );
          case AutoFillStatus.checking:
            return const SizedBox.shrink();
          case AutoFillStatus.blocked when isSleep:
            final text = HealthText(context);
            final health = filler.sleep!;
            return HealthNote(
              text.problem(health)!,
              detail: health.errorDetails,
              action: text.action(health),
              onAction: health.connect,
            );
          case AutoFillStatus.blocked:
            return ScreenTimeProblem(filler.screenTime);
          case AutoFillStatus.empty:
            return HealthNote(
              isSleep ? l10n.autoFillEmptySleep : l10n.autoFillEmptyScreenTime,
              action: l10n.healthRetry,
              onAction: () async =>
                  isSleep ? filler.sleep!.refresh() : unawaited(filler.screenTime.refresh()),
            );
          case AutoFillStatus.ready:
            return HealthNote(isSleep ? l10n.autoFillReadySleep : l10n.autoFillReadyScreenTime);
        }
      },
    );
  }
}
