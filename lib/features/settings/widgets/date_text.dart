import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

/// [date] with its month in full and its year: `December 28, 2026`.
String longDate(BuildContext context, DateTime date) => _format(context, date, DateFormat.yMMMMd);

/// [date] in short, without its year: `Dec 28`.
String shortDate(BuildContext context, DateTime date) => _format(context, date, DateFormat.MMMd);

/// Digits are Western in both languages, also where `intl` would not use them.
String _format(BuildContext context, DateTime date, DateFormat Function(String) skeleton) =>
    (skeleton(Localizations.localeOf(context).languageCode)..useNativeDigits = false).format(date);
