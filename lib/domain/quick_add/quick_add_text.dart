/// The kinds of [Lexeme].
enum LexemeType {
  /// A run of letters.
  word,

  /// A run of digits.
  number,

  /// Any other visible character, one at a time.
  symbol,
}

/// The smallest piece of the typed text the rules look at.
class Lexeme {
  /// Creates a lexeme.
  const Lexeme(this.type, this.text, this.start, this.end, {required this.glued});

  /// The kind.
  final LexemeType type;

  /// The folded text: see [foldCharacter].
  final String text;

  /// Where it starts in the typed text.
  final int start;

  /// One past where it ends in the typed text.
  final int end;

  /// Whether it touches the lexeme before it.
  final bool glued;

  /// Whether it is letters or digits.
  bool get isAlphanumeric => type != LexemeType.symbol;
}

const Map<String, String> _folded = <String, String>{
  'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ٱ': 'ا', //
  'ى': 'ي', 'ی': 'ي', 'ئ': 'ي', 'ؤ': 'و', 'ة': 'ه', 'ک': 'ك',
  '’': "'", '‘': "'", 'ʼ': "'",
  '–': '-', '—': '-', '−': '-', '‑': '-',
  '،': ',', '؛': ';', '٫': '.', '٪': '%', '⁄': '/', '！': '!', '＃': '#',
};

/// Reduces a character to the form the vocabulary is written in, or to an
/// empty string when it carries nothing: diacritics, the tatweel and
/// invisible direction marks.
///
/// Latin letters become lower case, every digit set becomes 0 to 9, and the
/// Arabic spellings people mix (hamza seats, ة and ه, ى and ي) become one.
/// A free-standing hamza stays: it is all that tells «غداء», lunch, from «غدا».
String foldCharacter(String character) {
  final code = character.codeUnitAt(0);
  if (code >= 0x0660 && code <= 0x0669) return String.fromCharCode(code - 0x0660 + 0x30);
  if (code >= 0x06F0 && code <= 0x06F9) return String.fromCharCode(code - 0x06F0 + 0x30);
  final isMark = (code >= 0x064B && code <= 0x065F) || code == 0x0670 || code == 0x0640;
  final isInvisible =
      (code >= 0x200B && code <= 0x200F) ||
      (code >= 0x202A && code <= 0x202E) ||
      (code >= 0x2060 && code <= 0x2069) ||
      code == 0x061C ||
      code == 0xFEFF;
  if (isMark || isInvisible) return '';
  final mapped = _folded[character];
  if (mapped != null) return mapped;
  final lower = character.toLowerCase();
  return lower.length == 1 ? lower : character;
}

/// Folds a whole string.
String foldText(String text) {
  final out = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    out.write(foldCharacter(text[i]));
  }
  return out.toString();
}

final RegExp _letter = RegExp(r'[\p{L}\p{M}]', unicode: true);
final RegExp _digit = RegExp('[0-9]');
final RegExp _space = RegExp(r'\s');

/// Splits [input] into lexemes. Text between a pair of quotation marks is
/// returned as symbols, so that no rule reads into a quoted name.
List<Lexeme> splitLexemes(String input) {
  final quoted = _quotedRanges(input);
  final out = <Lexeme>[];
  final buffer = StringBuffer();
  LexemeType? type;
  var start = 0;
  var end = 0;
  var glued = false;

  void flush() {
    if (type == null) return;
    out.add(Lexeme(type!, buffer.toString(), start, end, glued: glued));
    buffer.clear();
    type = null;
    glued = true;
  }

  for (var i = 0; i < input.length; i++) {
    final folded = foldCharacter(input[i]);
    if (folded.isEmpty) {
      // A mark belongs to the letter before it.
      if (type != null) end = i + 1;
      continue;
    }
    if (_space.hasMatch(folded)) {
      flush();
      glued = false;
      continue;
    }
    final inQuotes = quoted.any((range) => i >= range.$1 && i < range.$2);
    final next = inQuotes
        ? LexemeType.symbol
        : _digit.hasMatch(folded)
        ? LexemeType.number
        : _letter.hasMatch(folded)
        ? LexemeType.word
        : LexemeType.symbol;
    if (type != next || next == LexemeType.symbol) {
      flush();
      type = next;
      start = i;
    }
    // The private character matches nothing in the vocabulary.
    buffer.write(inQuotes ? '\uE000' : folded);
    end = i + 1;
  }
  flush();
  return out;
}

List<(int, int)> _quotedRanges(String input) => <(int, int)>[
  for (final match in RegExp('"[^"]+"|“[^”]+”|«[^»]+»').allMatches(input)) (match.start, match.end),
];

/// Characters that join what is on both sides of them into one name, as in
/// `monday.com`, "Friday's" and "24/7".
const Set<String> _joiners = <String>{'.', "'", '-', '/', '@', '_', '&', r'\', '+', ':'};

/// Read access to the lexemes, shared by all the rules.
class LexemeReader {
  /// Splits and wraps [input].
  LexemeReader(this.input) : lexemes = splitLexemes(input);

  /// The typed text.
  final String input;

  /// Its pieces.
  final List<Lexeme> lexemes;

  /// The number of pieces.
  int get length => lexemes.length;

  /// The folded text at [i], or an empty string outside the text.
  String at(int i) => i >= 0 && i < length ? lexemes[i].text : '';

  /// The characters at [i] as typed.
  String raw(int i) => input.substring(lexemes[i].start, lexemes[i].end);

  /// Whether [i] exists and touches the piece before it.
  bool isGlued(int i) => i > 0 && i < length && lexemes[i].glued;

  /// Whether [i] is a run of digits.
  bool isNumber(int i) => i >= 0 && i < length && lexemes[i].type == LexemeType.number;

  /// Finds the longest phrase of [table] that starts at [i]. The words of a
  /// phrase are separated by single spaces, punctuation included ("a . m").
  ({T value, int end})? look<T>(Map<String, T> table, int i) {
    if (i < 0 || i >= length) return null;
    ({T value, int end})? found;
    var phrase = '';
    for (var end = i + 1; end <= length && end <= i + 5; end++) {
      phrase = phrase.isEmpty ? at(i) : '$phrase ${at(end - 1)}';
      final value = table[phrase];
      if (value != null) found = (value: value, end: end);
    }
    return found;
  }

  /// The end of the longest phrase of [phrases] at [i], or `null`.
  int? skip(Set<String> phrases, int i) {
    if (i < 0 || i >= length) return null;
    int? found;
    var phrase = '';
    for (var end = i + 1; end <= length && end <= i + 5; end++) {
      phrase = phrase.isEmpty ? at(i) : '$phrase ${at(end - 1)}';
      if (phrases.contains(phrase)) found = end;
    }
    return found;
  }

  /// Whether a token may start at [i]: not inside a longer name or number.
  bool canStart(int i) {
    if (!isGlued(i)) return true;
    final before = lexemes[i - 1];
    if (before.isAlphanumeric) return !lexemes[i].isAlphanumeric && at(i) != '#' && at(i) != '!';
    if (const <String>{r'$', '€', '£'}.contains(before.text)) return false;
    if (before.text == '-' && isNumber(i)) return false;
    return !(_joiners.contains(before.text) && isGlued(i - 1) && lexemes[i - 2].isAlphanumeric);
  }

  /// Whether a token may end before [end].
  bool canEnd(int end) {
    if (end >= length || !isGlued(end)) return true;
    final after = lexemes[end];
    if (after.isAlphanumeric) return !lexemes[end - 1].isAlphanumeric;
    if (after.text == '%') return false;
    return !(_joiners.contains(after.text) && isGlued(end + 1) && lexemes[end + 1].isAlphanumeric);
  }
}
