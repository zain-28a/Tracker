import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/settings/app_settings.dart';
import '../../../ui/controls/controls.dart';
import '../day_start_sheet.dart';
import '../widgets/setting_block.dart';

/// Language and the hour at which a day starts.
class GeneralSection extends StatelessWidget {
  /// Creates the section.
  const GeneralSection({super.key});

  static const String _device = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final app = AppScope.of(context);
    final AppSettings settings = AppScope.settingsOf(context);
    return GroupedList(
      header: l10n.settingsSectionGeneral,
      children: <Widget>[
        SettingBlock(
          title: l10n.settingsLanguage,
          control: SegmentedControl<String>(
            segments: <Segment<String>>[
              Segment<String>(value: _device, label: l10n.settingsFollowDevice),
              Segment<String>(value: 'ar', label: l10n.settingsLanguageArabic),
              Segment<String>(value: 'en', label: l10n.settingsLanguageEnglish),
            ],
            selected: settings.languageCode ?? _device,
            onChanged: (code) {
              // A toast keeps the words of the language it was made in.
              UndoToastHost.maybeOf(context)?.dismiss();
              app.settings.update(
                (s) => code == _device
                    ? s.copyWith(followDeviceLanguage: true)
                    : s.copyWith(languageCode: code),
              );
            },
          ),
        ),
        GroupedRow(
          title: l10n.settingsDayStart,
          subtitle: l10n.settingsDayStartHint,
          value: dayStartLabel(context, settings.dayStartHour),
          showChevron: true,
          onPressed: () => showDayStartSheet(context),
        ),
      ],
    );
  }
}
