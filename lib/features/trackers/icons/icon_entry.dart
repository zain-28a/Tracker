import 'package:flutter/widgets.dart';

/// The groups of the tracker icons, in the order of the picker.
enum IconGroup {
  study,
  work,
  health,
  sleep,
  fitness,
  food,
  drink,
  faith,
  money,
  home,
  family,
  hobbies,
  travel,
  technology,
  quit,
  mood,
  nature,
  animals,
  vehicles,
  signs,
}

/// One icon a tracker can have: its drawings, its names and what it is
/// found by.
@immutable
class IconEntry {
  /// Describes an icon. The entries are written by `tool/tracker_icons`.
  const IconEntry({
    required this.key,
    required this.group,
    required this.filled,
    required this.outline,
    required this.english,
    required this.arabic,
  });

  /// What a tracker stores. Never changes: it is part of the user's data.
  final String key;

  /// Where the picker shows it.
  final IconGroup group;

  /// The filled drawing, the usual one.
  final IconData filled;

  /// The same drawing in lines.
  final IconData outline;

  /// The English name, then more search words, separated by commas.
  final String english;

  /// The Arabic name, then more search words, separated by commas.
  final String arabic;

  /// The name in [languageCode], for screen readers and the picker.
  String name(String languageCode) =>
      languageCode == 'ar' ? arabic.split('،').first : english.split(',').first;
}
