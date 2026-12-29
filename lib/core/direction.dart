import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show NumberFormat;

/// Lays its child out left to right in every language.
///
/// The owner's direction rule: geometry always runs left to right (the top
/// bar, the bottom bar order, charts, the day strip, progress bars,
/// timelines). Only running text and rows that are essentially text follow
/// the reading direction. Geometric widgets wrap themselves in this; text
/// inside them that should read naturally is wrapped in [ReadingDirection].
class GeometryLtr extends StatelessWidget {
  /// Forces left-to-right layout on [child].
  const GeometryLtr({super.key, required this.child});

  /// The geometric subtree.
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.ltr, child: child);
}

/// Restores the language's own reading direction inside a [GeometryLtr], for
/// a label or a block of text placed in a geometric layout.
class ReadingDirection extends StatelessWidget {
  /// Lays [child] out in the direction of the current locale.
  const ReadingDirection({super.key, required this.child});

  /// The text subtree.
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: readingDirectionOf(context), child: child);
}

/// The reading direction of the current locale, whatever the ambient
/// [Directionality] says.
TextDirection readingDirectionOf(BuildContext context) {
  final locale = Localizations.maybeLocaleOf(context);
  if (locale == null) return Directionality.maybeOf(context) ?? TextDirection.ltr;
  return isRtlLanguage(locale.languageCode) ? TextDirection.rtl : TextDirection.ltr;
}

/// Whether [languageCode] is written right to left.
bool isRtlLanguage(String languageCode) =>
    const <String>{'ar', 'fa', 'he', 'ur', 'ps', 'sd', 'ckb', 'dv', 'yi'}.contains(languageCode);

final RegExp _rtlLetters = RegExp(r'[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]');

/// The direction [text] itself is written in: right to left when it holds
/// Arabic letters, whatever surrounds it. A figure and its unit are laid out
/// in the direction of the unit: `1 h 20 min` runs left to right and its
/// Arabic form right to left.
TextDirection directionOfText(String text) =>
    _rtlLetters.hasMatch(text) ? TextDirection.rtl : TextDirection.ltr;

/// +1 when the ambient direction is left to right, -1 when right to left.
///
/// Multiply every hand-written horizontal offset and velocity by it in
/// widgets that follow the reading direction (list rows, form rows, pushes).
/// Geometry inside [GeometryLtr] always gets +1.
double dirSign(BuildContext context) => Directionality.of(context) == TextDirection.rtl ? -1 : 1;

/// Formats numbers, durations and clock times.
///
/// Digits are Western (0-9) in both languages and the separators never
/// change with the locale, so a figure looks the same everywhere. A formatted
/// figure is a left-to-right island: when it is placed inside Arabic text,
/// wrap it with [ltr].
abstract final class AppFormat {
  static const String _locale = 'en_US';

  /// A number with up to [maxDecimals] decimals and no trailing zeros:
  /// `1234.5` gives `1,234.5`. Set [grouping] to false for `1234.5`.
  static String number(num value, {int maxDecimals = 2, bool grouping = true}) {
    final pattern = StringBuffer(grouping ? '#,##0' : '0');
    if (maxDecimals > 0) pattern.write('.${'#' * maxDecimals}');
    final text = NumberFormat(pattern.toString(), _locale).format(value);
    return text == '-0' ? '0' : text;
  }

  /// A whole percentage without the sign: `0.784` gives `78`. The sign is set
  /// separately, in its own style.
  static String percent(double fraction) => number((fraction * 100).round(), maxDecimals: 0);

  /// A length of time as a counter: `1:24:10`, `24:10`, `0:07`.
  ///
  /// With [padHours] the hours are always shown with two digits
  /// (`01:24:10`), as on the running timer.
  static String timer(Duration duration, {bool padHours = false}) {
    final total = duration.isNegative ? 0 : duration.inSeconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    if (padHours) return '${_two(h)}:${_two(m)}:${_two(s)}';
    if (h > 0) return '$h:${_two(m)}:${_two(s)}';
    return '$m:${_two(s)}';
  }

  /// A length of time as hours and minutes: `1:20`, `0:45`. Seconds are
  /// dropped, not rounded.
  static String hoursMinutes(Duration duration) {
    final total = duration.isNegative ? 0 : duration.inMinutes;
    return '${total ~/ 60}:${_two(total % 60)}';
  }

  /// A length of time in words with short units: `1 h 20 min`, `45 min`,
  /// `30 s`, and `0 min` for nothing.
  ///
  /// Pass the localised units (`unitHourShort`, `unitMinuteShort`,
  /// `unitSecondShort`). Seconds appear only under one minute.
  ///
  /// With Arabic units the result is Arabic text: it reads right to left,
  /// hours first at the right, wherever it is placed, even in a chart.
  static String durationShort(
    Duration duration, {
    required String hourUnit,
    required String minuteUnit,
    required String secondUnit,
  }) {
    final total = duration.isNegative ? 0 : duration.inSeconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    final words = h == 0 && m == 0 && s > 0
        ? '$s $secondUnit'
        : <String>[if (h > 0) '$h $hourUnit', if (m > 0 || h == 0) '$m $minuteUnit'].join(' ');
    return directionOfText(words) == TextDirection.rtl ? _rtl(words) : words;
  }

  /// A time of day: `19:00` with [use24Hour], else `7:00` followed by the
  /// localised [am] or [pm] marker (`timeAm`, `timePm`).
  static String clock(
    int hour,
    int minute, {
    required bool use24Hour,
    required String am,
    required String pm,
  }) {
    assert(hour >= 0 && hour < 24 && minute >= 0 && minute < 60);
    if (use24Hour) return '${_two(hour)}:${_two(minute)}';
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '$h:${_two(minute)} ${hour < 12 ? am : pm}';
  }

  /// A whole hour as an axis label: `05:00` with [use24Hour], else `5`
  /// followed by the marker.
  static String hourLabel(
    int hour, {
    required bool use24Hour,
    required String am,
    required String pm,
  }) {
    assert(hour >= 0 && hour < 24);
    if (use24Hour) return '${_two(hour)}:00';
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '$h ${hour < 12 ? am : pm}';
  }

  /// Wraps [text] in a left-to-right isolate, so a figure such as `90 / 120`
  /// keeps its order inside an Arabic sentence.
  static String ltr(String text) => '\u2066$text\u2069';

  /// Wraps [text] in a right-to-left isolate. The web renderer does not honour
  /// the isolate everywhere; a right-to-left mark on each side settles it.
  static String _rtl(String text) => '\u2067\u200F$text\u200F\u2069';

  static String _two(int n) => n.toString().padLeft(2, '0');
}
