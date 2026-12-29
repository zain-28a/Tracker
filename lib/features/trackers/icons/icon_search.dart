import 'dart:ui' show Locale;

import '../../../domain/notes/text_folding.dart';
import '../../../l10n/app_localizations.dart';
import 'icon_catalog.g.dart';
import 'icon_entry.dart';

/// Finds icons by words in Arabic or English, whichever the app shows.
///
/// Texts are compared folded (`TextFolding`), so أ and ا, ة and ه, or a
/// missing hamza make no difference, and without «الـ».
abstract final class IconSearch {
  static final List<_Indexed> _index = <_Indexed>[for (final entry in iconCatalog) _Indexed(entry)];

  /// The icons that have every word of [query], or its beginning, best
  /// matches first. Nothing for an empty query.
  static List<IconEntry> find(String query) {
    final words = _words(query);
    if (words.isEmpty) return const <IconEntry>[];
    return _ranked((icon) {
      var score = 0;
      for (final word in words) {
        final match = icon.match(word, _typed);
        if (match == 0) return 0;
        score += match;
      }
      return score;
    });
  }

  /// The icons that fit a tracker called [name], at most [limit].
  static List<IconEntry> suggest(String name, {int limit = 6}) {
    final words = _words(name).where((w) => !_filler.contains(w));
    if (words.isEmpty) return const <IconEntry>[];
    return _ranked((icon) {
      var score = 0;
      for (final word in words) {
        score += icon.match(word, _related);
      }
      return score;
    }, keepAbove: 0.5).take(limit).toList();
  }

  /// The icons with a score, best first, leaving out those that reach only
  /// the share [keepAbove] of the best one.
  static List<IconEntry> _ranked(int Function(_Indexed icon) scoreOf, {double keepAbove = 0}) {
    final found = <(int, int)>[
      for (final (i, icon) in _index.indexed)
        if (scoreOf(icon) case final score when score > 0) (score, i),
    ];
    // Equal scores keep the order of the catalogue.
    found.sort((a, b) => a.$1 == b.$1 ? a.$2 - b.$2 : b.$1 - a.$1);
    return <IconEntry>[
      for (final (score, i) in found)
        if (score > found.first.$1 * keepAbove) _index[i].entry,
    ];
  }

  /// Someone is typing [query]: any word that begins with it counts.
  static bool _typed(String word, String query) => word.startsWith(query);

  /// Two forms of one word (run, runs; كتاب، كتابي): one begins with the
  /// other and is hardly longer.
  static bool _related(String word, String query) {
    final (short, long) = word.length < query.length ? (word, query) : (query, word);
    return short.length >= 3 && long.length - short.length <= 3 && long.startsWith(short);
  }

  /// The words of the heading of [group], in both languages.
  static Set<String> _groupWords(IconGroup group) => <String>{
    for (final language in const <String>['en', 'ar'])
      ..._words(lookupAppLocalizations(Locale(language)).editorIconGroup(group.name)),
  };

  static final RegExp _separators = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  static List<String> _words(String text) => <String>[
    for (final word in TextFolding.fold(text).split(_separators))
      if (word.isNotEmpty) _withoutArticle(word),
  ];

  static String _withoutArticle(String word) {
    for (final prefix in const <String>['وال', 'بال', 'ال', 'لل']) {
      if (word.length > prefix.length + 1 && word.startsWith(prefix)) {
        return word.substring(prefix.length);
      }
    }
    return word;
  }

  /// Words that say nothing about what is tracked, folded.
  static final Set<String> _filler = <String>{
    for (final word in const <String>[
      'a', 'an', 'the', 'of', 'in', 'on', 'to', 'and', 'or', 'my', 'no', 'with', 'for', 'at', //
      'time', 'day', 'daily', 'every', 'less', 'more', 'new', 'good',
      'في', 'من', 'على', 'إلى', 'عن', 'مع', 'بلا', 'كل', 'أو', 'لا', 'يوم', 'يومي',
      'وقت', 'عدد', 'قبل', 'بعد', 'ترك',
    ])
      TextFolding.fold(word),
  };
}

/// An icon with its words ready to compare.
class _Indexed {
  _Indexed(this.entry)
    : _name = <String>{
        ...IconSearch._words(entry.name('en')),
        ...IconSearch._words(entry.name('ar')),
      },
      _others = <String>{...IconSearch._words(entry.english), ...IconSearch._words(entry.arabic)},
      _group = IconSearch._groupWords(entry.group);

  final IconEntry entry;
  final Set<String> _name;
  final Set<String> _others;
  final Set<String> _group;

  /// How well [query] matches: the name before the other words, whole words
  /// before parts, the group's heading last, 0 for not at all.
  int match(String query, bool Function(String word, String query) partly) {
    if (_name.contains(query)) return 8;
    if (_others.contains(query)) return 6;
    if (_name.any((word) => partly(word, query))) return 3;
    if (_others.any((word) => partly(word, query))) return 2;
    if (_group.any((word) => partly(word, query))) return 1;
    return 0;
  }
}
