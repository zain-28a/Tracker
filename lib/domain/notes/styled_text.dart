import '../models/json.dart';

/// How a piece of text is set off. Several can cover the same letters.
enum TextMarkType {
  /// Bold.
  bold,

  /// Italic.
  italic,

  /// Underlined.
  underline,

  /// Drawn over with a highlighter.
  highlight,
}

/// One mark over the characters from [start] to [end] (exclusive), counted
/// in UTF-16 units as Flutter's text fields count them.
class TextMark {
  /// Creates a mark.
  const TextMark(this.type, this.start, this.end);

  /// What the mark does.
  final TextMarkType type;

  /// The first position covered.
  final int start;

  /// The first position no longer covered.
  final int end;

  @override
  bool operator ==(Object other) =>
      other is TextMark && other.type == type && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(type, start, end);

  @override
  String toString() => '${type.name}[$start, $end)';
}

/// A stretch of text whose letters all carry the same [marks]: the unit a
/// renderer turns into one span.
class StyledRun {
  /// Creates a run.
  const StyledRun(this.text, this.marks);

  /// The text of the run.
  final String text;

  /// The marks on all of it.
  final Set<TextMarkType> marks;

  @override
  bool operator ==(Object other) =>
      other is StyledRun &&
      other.text == text &&
      other.marks.length == marks.length &&
      other.marks.containsAll(marks);

  @override
  int get hashCode => Object.hash(text, Object.hashAllUnordered(marks));

  @override
  String toString() => '"$text" ${marks.map((mark) => mark.name).toList()}';
}

/// Text with [marks], immutable. Every edit returns a new value whose marks
/// still cover the same letters.
///
/// The marks are always in one normal form: inside the text, never empty,
/// ordered by type and start, and never two of one type that touch. Equal
/// looks are therefore equal values.
///
/// Positions are UTF-16 offsets. One that would cut a character in two (an
/// emoji is two units) is moved to that character's edge.
class StyledText {
  /// Creates a text; [marks] may come in any order and overlap, and reach
  /// outside the text.
  factory StyledText(String text, [Iterable<TextMark> marks = const <TextMark>[]]) =>
      StyledText._(text, _normalize(marks, text));

  /// A text that is all of one style.
  factory StyledText.styled(String text, Set<TextMarkType> marks) =>
      StyledText(text, <TextMark>[for (final type in marks) TextMark(type, 0, text.length)]);

  const StyledText._(this.text, this.marks);

  /// Reads a text written by [toJson]. Marks of a kind this version does not
  /// know are left out: losing a style is better than losing the note.
  factory StyledText.read(JsonReader json) => StyledText(
    json.string('text'),
    json.objects('marks', (mark) {
      final type = TextMarkType.values.asNameMap()[mark.string('type')];
      return type == null ? null : TextMark(type, mark.integer('start'), mark.integer('end'));
    }).nonNulls,
  );

  /// No text.
  static const StyledText empty = StyledText._('', <TextMark>[]);

  /// The plain text.
  final String text;

  /// The marks, in normal form.
  final List<TextMark> marks;

  /// The length in UTF-16 units.
  int get length => text.length;

  /// Whether there is no text.
  bool get isEmpty => text.isEmpty;

  /// The part from [start] to [end], by default to the end.
  StyledText slice(int start, [int? end]) {
    final from = _characterStart(text, start);
    final to = _characterStart(text, end ?? length);
    if (from == 0 && to == length) return this;
    if (to <= from) return empty;
    return StyledText(text.substring(from, to), <TextMark>[
      for (final mark in marks) TextMark(mark.type, mark.start - from, mark.end - from),
    ]);
  }

  /// This text followed by [other]: what merging two paragraphs does.
  StyledText followedBy(StyledText other) {
    if (other.isEmpty) return this;
    if (isEmpty) return other;
    return StyledText(text + other.text, <TextMark>[
      ...marks,
      for (final mark in other.marks) TextMark(mark.type, mark.start + length, mark.end + length),
    ]);
  }

  /// The parts before and after [offset]: what splitting a paragraph does.
  (StyledText, StyledText) split(int offset) => (slice(0, offset), slice(offset));

  /// [inserted] put in at [offset]. It takes [marks], or, when they are not
  /// given, those that typing there continues ([marksForTyping]).
  StyledText insert(int offset, String inserted, {Set<TextMarkType>? marks}) =>
      insertStyled(offset, StyledText.styled(inserted, marks ?? marksForTyping(offset)));

  /// [inserted] put in at [offset] with its own marks, as pasting does.
  StyledText insertStyled(int offset, StyledText inserted) =>
      slice(0, offset).followedBy(inserted).followedBy(slice(offset));

  /// The text without the part from [start] to [end].
  StyledText delete(int start, int end) =>
      end <= start ? this : slice(0, start).followedBy(slice(_characterEnd(text, end)));

  /// The part from [start] to [end] replaced with [replacement]. It takes
  /// [marks], or those of the first character it replaces.
  StyledText replace(int start, int end, String replacement, {Set<TextMarkType>? marks}) {
    if (end <= start) return insert(start, replacement, marks: marks);
    final style = marks ?? marksOn(start);
    return delete(start, end).insert(_characterStart(text, start), replacement, marks: style);
  }

  /// This text after a text field changed it to [newText].
  ///
  /// Finds the one place that changed and edits only that, so the marks
  /// around it stay. [caret], the cursor after the change, settles where a
  /// repeated letter was typed; [marks] is the style chosen for new text,
  /// if any.
  StyledText edited(String newText, {int? caret, Set<TextMarkType>? marks}) {
    if (newText == text) return this;
    final shorter = newText.length < length ? newText.length : length;
    var suffixLimit = shorter;
    if (caret != null && caret >= 0 && newText.length - caret < suffixLimit) {
      suffixLimit = newText.length - caret < 0 ? 0 : newText.length - caret;
    }
    var suffix = 0;
    while (suffix < suffixLimit &&
        text.codeUnitAt(length - 1 - suffix) == newText.codeUnitAt(newText.length - 1 - suffix)) {
      suffix++;
    }
    if (suffix > 0 && _isLow(newText.codeUnitAt(newText.length - suffix))) suffix--;
    var prefix = 0;
    while (prefix < shorter - suffix && text.codeUnitAt(prefix) == newText.codeUnitAt(prefix)) {
      prefix++;
    }
    if (prefix > 0 && _isHigh(newText.codeUnitAt(prefix - 1))) prefix--;
    return replace(
      prefix,
      length - suffix,
      newText.substring(prefix, newText.length - suffix),
      marks: marks,
    );
  }

  /// [type] put over the part from [start] to [end].
  StyledText mark(TextMarkType type, int start, int end) =>
      end <= start ? this : StyledText(text, <TextMark>[...marks, TextMark(type, start, end)]);

  /// [type] taken off the part from [start] to [end].
  StyledText unmark(TextMarkType type, int start, int end) {
    if (end <= start) return this;
    final from = _characterStart(text, start);
    final to = _characterEnd(text, end);
    return StyledText(text, <TextMark>[
      for (final mark in marks)
        if (mark.type != type)
          mark
        else ...<TextMark>[
          TextMark(type, mark.start, mark.end < from ? mark.end : from),
          TextMark(type, mark.start > to ? mark.start : to, mark.end),
        ],
    ]);
  }

  /// What a style button does with a selection: takes [type] off when all of
  /// it has it, puts it on otherwise.
  StyledText toggle(TextMarkType type, int start, int end) =>
      covers(type, start, end) ? unmark(type, start, end) : mark(type, start, end);

  /// Whether all of the part from [start] to [end] has [type]. False for an
  /// empty part.
  bool covers(TextMarkType type, int start, int end) =>
      start < end &&
      marks.any((mark) => mark.type == type && mark.start <= start && mark.end >= end);

  /// The marks on the character at [offset].
  Set<TextMarkType> marksOn(int offset) => <TextMarkType>{
    for (final mark in marks)
      if (mark.start <= offset && offset < mark.end) mark.type,
  };

  /// The marks that text typed at [offset] continues: those of the character
  /// before it, and none at the start.
  Set<TextMarkType> marksForTyping(int offset) =>
      offset <= 0 ? const <TextMarkType>{} : marksOn(offset - 1);

  /// The text cut into runs of one style each, for rendering.
  List<StyledRun> get runs {
    final edges = <int>{
      0,
      length,
      for (final mark in marks) ...<int>[mark.start, mark.end],
    }.toList()..sort();
    return <StyledRun>[
      for (var i = 0; i + 1 < edges.length; i++)
        StyledRun(text.substring(edges[i], edges[i + 1]), marksOn(edges[i])),
    ];
  }

  /// The text as JSON.
  JsonMap toJson() => <String, Object?>{
    'text': text,
    if (marks.isNotEmpty)
      'marks': <JsonMap>[
        for (final mark in marks)
          <String, Object?>{'type': mark.type.name, 'start': mark.start, 'end': mark.end},
      ],
  };

  static List<TextMark> _normalize(Iterable<TextMark> marks, String text) {
    final length = text.length;
    final sorted =
        <TextMark>[
          for (final mark in marks)
            if (mark.start < length && mark.end > 0 && mark.start < mark.end)
              TextMark(mark.type, _characterStart(text, mark.start), _characterEnd(text, mark.end)),
        ]..sort((a, b) {
          final byType = a.type.index.compareTo(b.type.index);
          return byType != 0 ? byType : a.start.compareTo(b.start);
        });
    final result = <TextMark>[];
    for (final mark in sorted) {
      final last = result.lastOrNull;
      if (last == null || last.type != mark.type || last.end < mark.start) {
        result.add(mark);
      } else if (mark.end > last.end) {
        result.last = TextMark(mark.type, last.start, mark.end);
      }
    }
    return List<TextMark>.unmodifiable(result);
  }

  static bool _isHigh(int unit) => unit & 0xFC00 == 0xD800;

  static bool _isLow(int unit) => unit & 0xFC00 == 0xDC00;

  static bool _cutsCharacter(String text, int offset) =>
      offset > 0 &&
      offset < text.length &&
      _isLow(text.codeUnitAt(offset)) &&
      _isHigh(text.codeUnitAt(offset - 1));

  /// [offset] inside the text, moved back out of a two-unit character.
  static int _characterStart(String text, int offset) {
    final inside = offset.clamp(0, text.length);
    return _cutsCharacter(text, inside) ? inside - 1 : inside;
  }

  /// [offset] inside the text, moved on past a two-unit character.
  static int _characterEnd(String text, int offset) {
    final inside = offset.clamp(0, text.length);
    return _cutsCharacter(text, inside) ? inside + 1 : inside;
  }

  @override
  bool operator ==(Object other) =>
      other is StyledText && other.text == text && sameItems(other.marks, marks);

  @override
  int get hashCode => Object.hash(text, Object.hashAll(marks));

  @override
  String toString() => 'StyledText("$text", $marks)';
}
