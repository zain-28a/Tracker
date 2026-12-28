import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';

export '../../l10n/app_localizations.dart' show AppLocalizations;

/// Shorthand for the generated strings: `context.l10n.actionSave`.
extension AppLocalizationsContext on BuildContext {
  /// The strings of the current language.
  AppLocalizations get l10n => AppLocalizations.of(this);
}
