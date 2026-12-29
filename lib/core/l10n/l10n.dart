import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';
import '../direction.dart';

export '../../l10n/app_localizations.dart' show AppLocalizations;

/// Shorthand for the generated strings: `context.l10n.actionSave`.
extension AppLocalizationsContext on BuildContext {
  /// The strings of the current language.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Durations with the units of the current language.
extension LocalizedDurations on AppLocalizations {
  /// `1 h 20 min`; see [AppFormat.durationShort].
  String durationShort(Duration duration) => AppFormat.durationShort(
    duration,
    hourUnit: unitHourShort,
    minuteUnit: unitMinuteShort,
    secondUnit: unitSecondShort,
  );
}
