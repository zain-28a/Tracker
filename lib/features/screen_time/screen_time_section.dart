import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../ui/controls/controls.dart';
import 'screen_time_problem.dart';
import 'screen_time_text.dart';

/// The group on the Settings screen: the switch, what it reads, the daily
/// limit, and where the permission stands. Off until the user turns it on.
class ScreenTimeSection extends StatefulWidget {
  /// Creates the section. Only for platforms whose source is supported.
  const ScreenTimeSection({super.key});

  /// The limit offered when one is first set.
  static const int defaultLimit = 180;

  /// The step, and the smallest limit, in minutes.
  static const int step = 15;

  @override
  State<ScreenTimeSection> createState() => _ScreenTimeSectionState();
}

class _ScreenTimeSectionState extends State<ScreenTimeSection> {
  late final AppServices _app = AppScope.of(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_app.screenTime.start());
    });
  }

  void _enable(bool on) =>
      unawaited(_app.settings.update((s) => s.copyWith(screenTimeEnabled: on)));

  void _limit(int? minutes) => unawaited(
    _app.settings.update(
      (s) => s.copyWith(screenTimeLimitMinutes: minutes, noScreenTimeLimit: minutes == null),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = AppScope.settingsOf(context);
    final on = settings.screenTimeEnabled;
    final limit = settings.screenTimeLimitMinutes;
    final controller = _app.screenTime;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final text = ScreenTimeText(context);
        String minutes(num value) => text.duration(Duration(minutes: value.round()));
        return GroupedList(
          header: l10n.screenTimeTitle,
          footer: l10n.screenTimeExplanation,
          children: <Widget>[
            GroupedRow(
              title: l10n.screenTimeSwitch,
              trailing: AppToggle(
                value: on,
                semanticLabel: l10n.screenTimeSwitch,
                onChanged: _enable,
              ),
            ),
            if (on && text.problem(controller.status) != null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.tilePadding),
                child: ScreenTimeProblem(controller),
              ),
            if (on)
              GroupedRow(
                title: l10n.screenTimeLimit,
                subtitle: l10n.screenTimeLimitHint,
                trailing: AppToggle(
                  value: limit != null,
                  semanticLabel: l10n.screenTimeLimit,
                  onChanged: (set) => _limit(set ? ScreenTimeSection.defaultLimit : null),
                ),
              ),
            if (on && limit != null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.tilePadding),
                child: Center(
                  child: ValueStepper(
                    value: limit,
                    min: ScreenTimeSection.step,
                    max: 24 * 60 - ScreenTimeSection.step,
                    step: ScreenTimeSection.step,
                    format: minutes,
                    valueWidth: 120,
                    semanticLabel: l10n.screenTimeLimit,
                    decreaseLabel: l10n.screenTimeLimitLess,
                    increaseLabel: l10n.screenTimeLimitMore,
                    onChanged: (next) => _limit(next.round()),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
