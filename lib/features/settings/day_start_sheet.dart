import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';

/// The hour [hour] as the device writes times: `5:00 AM` or `05:00`.
String dayStartLabel(BuildContext context, int hour) {
  final l10n = context.l10n;
  return AppFormat.clock(
    hour,
    0,
    use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
    am: l10n.timeAm,
    pm: l10n.timePm,
  );
}

/// Opens the sheet that sets the hour at which a day starts. The choice is
/// taken over with the button; closing the sheet leaves the setting alone.
Future<void> showDayStartSheet(BuildContext context) async {
  final l10n = context.l10n;
  final settings = AppScope.of(context).settings;
  final hour = ValueNotifier<int>(settings.value.dayStartHour);
  await showAppSheet<void>(
    context,
    title: l10n.settingsDayStart,
    barrierLabel: l10n.actionClose,
    builder: (context) => _DayStartPicker(hour: hour),
    footer: (context) => PrimaryButton(
      label: context.l10n.actionSave,
      onPressed: () {
        settings.update((s) => s.copyWith(dayStartHour: hour.value));
        AppSheetController.of(context).close();
      },
    ),
  );
}

class _DayStartPicker extends StatelessWidget {
  const _DayStartPicker({required this.hour});

  final ValueNotifier<int> hour;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<int>(
      valueListenable: hour,
      builder: (context, value, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          WheelGroup(
            direction: Directionality.of(context),
            slots: <WheelSlot>[
              WheelSlot(
                wheel: WheelPicker(
                  itemCount: 24,
                  index: value,
                  looping: true,
                  labelOf: (i) => dayStartLabel(context, i),
                  semanticLabel: l10n.settingsDayStartWheel,
                  onChanged: (i) => hour.value = i,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // The hour before the start is the one people are unsure about.
          Text(
            l10n.settingsDayStartExample(dayStartLabel(context, (value + 23) % 24)),
            style: AppText.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.settingsDayStartKept, style: AppText.meta, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}
