/// A text reduced to what counts when searching, and where each letter of it
/// came from.
class FoldedText {
  const FoldedText._(this.text, this._offsets);

  /// The folded text.
  final String text;

  /// For each position of [text], and its end, the position in the original.
  final List<int> _offsets;

  /// The range of the original that `text[start, end)` came from, with any
  /// marks that were dropped after its last letter. Half of a letter that
  /// folds to two gives the whole letter.
  (int, int) originalRange(int start, int end) {
    var last = end;
    while (last > start && last + 1 < _offsets.length && _offsets[last] == _offsets[last - 1]) {
      last++;
    }
    return (_offsets[start], _offsets[last]);
  }
}

/// Makes texts that a reader would call the same compare as the same.
///
/// - Arabic vowel marks, the stretching stroke (tatweel) and invisible
///   direction marks are dropped.
/// - Every form of alef is one (أ إ آ ٱ ا), as are ؤ and و, ئ and ي, ى and ي,
///   ة and ه; a hamza on its own is dropped. The Persian ک and ی read as the
///   Arabic letters.
/// - Arabic and Persian digits read as Western ones.
/// - Latin letters lose their case.
abstract final class TextFolding {
  /// The folded form of [text].
  static String fold(String text) => foldWithOffsets(text).text;

  /// The folded form of [text] with the way back to the original, for
  /// highlighting what matched.
  static FoldedText foldWithOffsets(String text) {
    final folded = StringBuffer();
    final offsets = <int>[];
    var position = 0;
    for (final rune in text.runes) {
      final replacement = _foldRune(rune);
      folded.write(replacement);
      for (var i = 0; i < replacement.length; i++) {
        offsets.add(position);
      }
      position += rune > 0xFFFF ? 2 : 1;
    }
    offsets.add(text.length);
    return FoldedText._(folded.toString(), offsets);
  }

  static String _foldRune(int rune) {
    // Lower-case Latin letters and spaces, the common case beside Arabic.
    if (rune < 0x41 || (rune > 0x5A && rune < 0x80)) return String.fromCharCode(rune);
    if (_isDropped(rune)) return '';
    final letter = _letters[rune];
    if (letter != null) return letter;
    if (rune >= 0x0660 && rune <= 0x0669) return String.fromCharCode(rune - 0x0660 + 0x30);
    if (rune >= 0x06F0 && rune <= 0x06F9) return String.fromCharCode(rune - 0x06F0 + 0x30);
    return String.fromCharCode(rune).toLowerCase();
  }

  static bool _isDropped(int rune) =>
      (rune >= 0x064B && rune <= 0x065F) || // vowel marks, combining hamza
      rune == 0x0670 || // small alef
      rune == 0x0640 || // tatweel
      rune == 0x0621 || // hamza on its own
      (rune >= 0x0610 && rune <= 0x061A) || // signs over words
      rune == 0x061C || // Arabic letter mark
      (rune >= 0x06D6 && rune <= 0x06ED && !_isSpacingSign(rune)) || // Quranic marks
      (rune >= 0x08D3 && rune <= 0x08FF) || // more vowel marks
      (rune >= 0x0300 && rune <= 0x036F) || // combining Latin accents
      (rune >= 0x200B && rune <= 0x200F) || // zero-width and direction marks
      (rune >= 0x202A && rune <= 0x202E) ||
      (rune >= 0x2066 && rune <= 0x2069) ||
      rune == 0xFEFF;

  static bool _isSpacingSign(int rune) => rune == 0x06DD || rune == 0x06DE || rune == 0x06E9;

  static const Map<int, String> _letters = <int, String>{
    0x0622: '\u0627', // alef with madda
    0x0623: '\u0627', // alef with hamza above
    0x0625: '\u0627', // alef with hamza below
    0x0671: '\u0627', // alef wasla
    0x0624: '\u0648', // waw with hamza
    0x0626: '\u064A', // yeh with hamza
    0x0649: '\u064A', // alef maksura
    0x06CC: '\u064A', // Persian yeh
    0x0629: '\u0647', // teh marbuta
    0x06A9: '\u0643', // Persian kaf
    0xFEFB: '\u0644\u0627', // lam-alef drawn as one letter, as in pasted text
    0xFEFC: '\u0644\u0627',
    0xFEF5: '\u0644\u0627',
    0xFEF6: '\u0644\u0627',
    0xFEF7: '\u0644\u0627',
    0xFEF8: '\u0644\u0627',
    0xFEF9: '\u0644\u0627',
    0xFEFA: '\u0644\u0627',
  };
}
