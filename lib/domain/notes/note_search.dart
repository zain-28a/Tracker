import 'note.dart';
import 'text_folding.dart';

/// Part of a text and the ranges in it to highlight.
class MatchedText {
  /// Creates a matched text.
  const MatchedText(
    this.text, {
    this.ranges = const <(int, int)>[],
    this.cutBefore = false,
    this.cutAfter = false,
  });

  /// The text to show.
  final String text;

  /// The matches, as start and end (exclusive) in [text], in order and not
  /// overlapping.
  final List<(int, int)> ranges;

  /// Whether the original goes on before [text], to be shown by an ellipsis.
  final bool cutBefore;

  /// Whether the original goes on after [text].
  final bool cutAfter;
}

/// A note that a search found.
class NoteSearchHit {
  /// Creates a hit.
  const NoteSearchHit({
    required this.note,
    required this.score,
    required this.title,
    required this.snippet,
  });

  /// The note.
  final Note note;

  /// How well it fits; higher is better.
  final int score;

  /// The title, with its matches.
  final MatchedText title;

  /// The part of the body around the first match, or its beginning when the
  /// match is elsewhere. On one line.
  final MatchedText snippet;
}

/// Searches notes by their words, blind to vowel marks, hamzas and case (see
/// [TextFolding]).
///
/// Every word of the query has to occur, in the title, the tags or the body,
/// also inside a word: «كتاب» finds «والكتاب». A word that starts with `#`
/// looks at tags only. Keep one instance while a search field is open: it
/// remembers the folded text of each note between keystrokes.
class NoteSearch {
  final Map<String, _Indexed> _index = <String, _Indexed>{};

  /// The [notes] that match [query], the best first; nothing for a query
  /// without words.
  List<NoteSearchHit> search(Iterable<Note> notes, String query) {
    final words = TextFolding.fold(query)
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty && word != '#')
        .toSet();
    if (words.isEmpty) return const <NoteSearchHit>[];
    final hits = <NoteSearchHit>[];
    final seen = <String>{};
    for (final note in notes) {
      seen.add(note.id);
      var indexed = _index[note.id];
      if (indexed == null || !indexed.isFor(note)) indexed = _index[note.id] = _Indexed(note);
      final hit = indexed.match(note, words);
      if (hit != null) hits.add(hit);
    }
    _index.removeWhere((id, _) => !seen.contains(id));
    return hits..sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : Note.compare(a.note, b.note);
    });
  }
}

/// The folded text of one note.
class _Indexed {
  _Indexed(Note note)
    : _updatedAt = note.updatedAt,
      _titleText = note.title,
      // One line, position for position, so ranges stay valid.
      _bodyText = note.document.plainText.replaceAll(RegExp(r'[\n\r\t]'), ' '),
      _tags = note.tags.map(TextFolding.fold).toList();

  static const int _titleStart = 8, _titleInside = 6, _tagStart = 5, _tagInside = 4;
  static const int _bodyStart = 3, _bodyInside = 2;

  /// How much of the body a snippet shows before and after the match.
  static const int _before = 32, _after = 96;

  final DateTime _updatedAt;
  final String _titleText;
  final String _bodyText;
  final List<String> _tags;
  late final FoldedText _title = TextFolding.foldWithOffsets(_titleText);
  late final FoldedText _body = TextFolding.foldWithOffsets(_bodyText);

  bool isFor(Note note) => note.updatedAt.isAtSameMomentAs(_updatedAt);

  NoteSearchHit? match(Note note, Set<String> words) {
    var score = 0;
    for (final word in words) {
      final best = word.startsWith('#') ? _tagScore(word.substring(1)) : _score(word);
      if (best == 0) return null;
      score += best;
    }
    final plain = words.where((word) => !word.startsWith('#')).toSet();
    return NoteSearchHit(
      note: note,
      score: score,
      title: MatchedText(_titleText, ranges: _ranges(_title, plain)),
      snippet: _snippet(_ranges(_body, plain)),
    );
  }

  int _score(String word) {
    final inTitle = _textScore(_title.text, word, _titleStart, _titleInside);
    if (inTitle > 0) return inTitle;
    final inTags = _tagScore(word);
    return inTags > 0 ? inTags : _textScore(_body.text, word, _bodyStart, _bodyInside);
  }

  int _tagScore(String word) {
    var best = 0;
    for (final tag in _tags) {
      final score = tag.startsWith(word) ? _tagStart : (tag.contains(word) ? _tagInside : 0);
      if (score > best) best = score;
    }
    return best;
  }

  static final RegExp _wordCharacter = RegExp(r'[\p{L}\p{N}]', unicode: true);

  static int _textScore(String text, String word, int atStart, int inside) {
    var index = text.indexOf(word);
    if (index < 0) return 0;
    while (index >= 0) {
      if (index == 0 || !_wordCharacter.hasMatch(text[index - 1])) return atStart;
      index = text.indexOf(word, index + 1);
    }
    return inside;
  }

  static List<(int, int)> _ranges(FoldedText folded, Set<String> words) {
    final found = <(int, int)>[];
    for (final word in words) {
      for (
        var index = folded.text.indexOf(word);
        index >= 0;
        index = folded.text.indexOf(word, index + word.length)
      ) {
        found.add(folded.originalRange(index, index + word.length));
      }
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    final merged = <(int, int)>[];
    for (final (start, end) in found) {
      if (merged.isEmpty || start > merged.last.$2) {
        merged.add((start, end));
      } else if (end > merged.last.$2) {
        merged.last = (merged.last.$1, end);
      }
    }
    return merged;
  }

  MatchedText _snippet(List<(int, int)> ranges) {
    final first = ranges.firstOrNull;
    var start = first == null || first.$1 <= _before ? 0 : first.$1 - _before;
    var end = (first?.$2 ?? 0) + _after;
    if (end > _bodyText.length) end = _bodyText.length;
    // Cut between words, unless that would cut the match itself.
    if (start > 0) {
      final space = _bodyText.indexOf(' ', start);
      start = space >= 0 && space < first!.$1 ? space + 1 : first!.$1;
    }
    if (end < _bodyText.length) {
      final space = _bodyText.lastIndexOf(' ', end);
      if (space > (first?.$2 ?? 0)) end = space;
      if (end > start && _bodyText.codeUnitAt(end) & 0xFC00 == 0xDC00) end--;
    }
    return MatchedText(
      _bodyText.substring(start, end),
      ranges: <(int, int)>[
        for (final (from, to) in ranges)
          if (from >= start && to <= end) (from - start, to - start),
      ],
      cutBefore: start > 0,
      cutAfter: end < _bodyText.length,
    );
  }
}
