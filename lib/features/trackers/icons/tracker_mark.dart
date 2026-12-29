import 'package:flutter/widgets.dart';

import 'icon_catalog.g.dart';
import 'icon_entry.dart';

/// What a tracker shows as its sign: a drawn icon, an emoji or letters.
///
/// A tracker stores the [key] of its mark (`Tracker.icon`), never a code
/// point, so the drawings can change without touching the user's data:
///
/// * `swim`: the filled icon of that name; `swim.line`: its outline;
/// * `emoji:🏊`: an emoji;
/// * `text:AB`: one or two letters.
///
/// Keys are part of the export format. An unknown one, from a later version,
/// is kept as it is and drawn as [fallback].
@immutable
sealed class TrackerMark {
  const TrackerMark();

  /// Reads a stored key.
  factory TrackerMark.parse(String key) {
    if (key.startsWith(EmojiMark._prefix)) {
      final emoji = EmojiMark.firstIn(key.substring(EmojiMark._prefix.length));
      return emoji == null ? fallback : EmojiMark(emoji);
    }
    if (key.startsWith(LettersMark._prefix)) {
      final letters = LettersMark.clean(key.substring(LettersMark._prefix.length));
      return letters.isEmpty ? fallback : LettersMark(letters);
    }
    final outline = key.endsWith(IconMark._outlineSuffix);
    final name = outline ? key.substring(0, key.length - IconMark._outlineSuffix.length) : key;
    final entry = _byKey[name];
    return entry == null ? fallback : IconMark(entry, outline: outline);
  }

  /// The key of a new tracker's icon.
  static const String fallbackKey = 'star';

  /// The mark of a new tracker, and of an unknown key.
  static final IconMark fallback = IconMark(_byKey[fallbackKey]!);

  static final Map<String, IconEntry> _byKey = <String, IconEntry>{
    for (final entry in iconCatalog) entry.key: entry,
  };

  /// What the tracker stores.
  String get key;

  @override
  bool operator ==(Object other) => other is TrackerMark && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// A drawn icon, filled or in lines.
class IconMark extends TrackerMark {
  /// The mark of [entry].
  const IconMark(this.entry, {this.outline = false});

  static const String _outlineSuffix = '.line';

  /// The icon.
  final IconEntry entry;

  /// Whether it is drawn in lines.
  final bool outline;

  /// The drawing.
  IconData get icon => outline ? entry.outline : entry.filled;

  @override
  String get key => outline ? '${entry.key}$_outlineSuffix' : entry.key;
}

/// An emoji.
class EmojiMark extends TrackerMark {
  /// The mark of one [emoji].
  const EmojiMark(this.emoji);

  static const String _prefix = 'emoji:';

  /// One emoji, with its skin tone or joined parts.
  final String emoji;

  @override
  String get key => '$_prefix$emoji';

  /// The last emoji typed in [text], or `null` when there is none.
  static String? lastIn(String text) => text.characters.where(_isEmoji).lastOrNull;

  /// The first emoji of [text], or `null` when there is none.
  static String? firstIn(String text) => text.characters.where(_isEmoji).firstOrNull;

  static bool _isEmoji(String character) {
    final runes = character.runes;
    // A plain sign asks to be drawn as an emoji with U+FE0F (❤️, 1️⃣).
    if (runes.contains(0xFE0F)) return true;
    final first = runes.first;
    return (first >= 0x1F000 && first <= 0x1FAFF) ||
        (first >= 0x2600 && first <= 0x27BF) ||
        const <int>{0x231A, 0x231B, 0x23E9, 0x23F0, 0x23F3, 0x2B50, 0x2B55}.contains(first);
  }
}

/// One or two letters or digits.
class LettersMark extends TrackerMark {
  /// The mark of [letters], already passed through [clean].
  const LettersMark(this.letters);

  static const String _prefix = 'text:';

  /// The most letters a mark holds.
  static const int maxLength = 2;

  /// The letters.
  final String letters;

  @override
  String get key => '$_prefix$letters';

  /// [text] without spaces, cut to what fits.
  static String clean(String text) =>
      text.replaceAll(RegExp(r'\s'), '').characters.take(maxLength).string;

  /// Letters that could stand for a tracker called [name]: its first letter,
  /// its first two, and the first letters of its first two words.
  static List<String> suggestions(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        // «الـ» says nothing about the word.
        .map((w) => w.length > 3 && w.startsWith('ال') ? w.substring(2) : w)
        .toList();
    if (words.isEmpty) return const <String>[];
    final first = words.first.characters;
    return <String>{
      first.take(1).string.toUpperCase(),
      if (words.length > 1) '${first.take(1)}${words[1].characters.take(1)}'.toUpperCase(),
      if (first.length > 1) first.take(2).string,
    }.toList();
  }
}
