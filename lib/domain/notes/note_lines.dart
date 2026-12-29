import 'note_block.dart';
import 'note_document.dart';
import 'styled_text.dart';

/// What a line of a note is, whether it is a block of its own or an item of a
/// checklist.
enum LineKind {
  /// Running text.
  paragraph,

  /// A heading.
  heading,

  /// An item of a bulleted list.
  bullet,

  /// An item of a numbered list.
  numbered,

  /// An item of a checklist.
  check;

  static LineKind _of(TextBlockStyle style) => LineKind.values.byName(style.name);

  TextBlockStyle get _style => TextBlockStyle.values.byName(name);
}

/// One row of a note: a [NoteTextLine], or a picture or drawing, which stands
/// for itself.
sealed class NoteLineRow {
  const NoteLineRow(this.id);

  /// The id of the block, or of the item of a checklist.
  final String id;
}

/// A line of text.
class NoteTextLine extends NoteLineRow {
  /// Creates a line.
  const NoteTextLine(super.id, this.kind, this.text, {this.isDone = false, this.list});

  /// What it is.
  final LineKind kind;

  /// Its text.
  final StyledText text;

  /// Whether it is ticked, on a checklist.
  final bool isDone;

  /// The checklist it is in, or `null` when it still has to find one.
  final String? list;

  /// A copy with some values replaced. A line that becomes another kind joins or
  /// leaves its checklist.
  NoteTextLine copyWith({String? id, LineKind? kind, StyledText? text}) => NoteTextLine(
    id ?? this.id,
    kind ?? this.kind,
    text ?? this.text,
    isDone: isDone && (kind ?? this.kind) == LineKind.check,
    list: kind == null || kind == this.kind ? list : null,
  );
}

/// A picture or a drawing.
class NoteOtherRow extends NoteLineRow {
  /// Creates the row of [block].
  NoteOtherRow(this.block) : super(block.id);

  /// The block.
  final NoteBlock block;
}

/// A place in the text of a note: in the line [line], [offset] UTF-16 units from
/// its start.
typedef LinePlace = ({String line, int offset});

/// A note as the lines one sees, for edits that reach over several of them.
/// Lines keep their ids whatever they are turned into.
class NoteLines {
  /// Creates the rows.
  const NoteLines(this.rows);

  /// The rows of [document].
  factory NoteLines.of(NoteDocument document) => NoteLines(<NoteLineRow>[
    for (final block in document.blocks)
      ...switch (block) {
        TextBlock() => <NoteLineRow>[NoteTextLine(block.id, LineKind._of(block.style), block.text)],
        ChecklistBlock() => <NoteLineRow>[
          for (final item in block.items)
            NoteTextLine(item.id, LineKind.check, item.text, isDone: item.isDone, list: block.id),
        ],
        ImageBlock() || InkBlock() => <NoteLineRow>[NoteOtherRow(block)],
      },
  ]);

  /// The rows, from the top.
  final List<NoteLineRow> rows;

  /// Where the row [id] is, or -1.
  int indexOf(String id) => rows.indexWhere((row) => row.id == id);

  /// The rows as blocks. Items that follow each other form one checklist; one
  /// that has no list yet joins that above it, else that below.
  NoteDocument toDocument(String Function() newId) {
    final blocks = <NoteBlock>[];
    final used = <String>{};
    var items = <ChecklistItem>[];
    String? list;
    void close() {
      if (items.isEmpty) return;
      final id = list != null && used.add(list!) ? list! : newId();
      blocks.add(ChecklistBlock(id, items));
      items = <ChecklistItem>[];
      list = null;
    }

    for (final row in rows) {
      switch (row) {
        case NoteTextLine(kind: LineKind.check):
          if (row.list != null && list != null && row.list != list) close();
          list ??= row.list;
          items.add(ChecklistItem(row.id, text: row.text, isDone: row.isDone));
        case NoteTextLine():
          close();
          blocks.add(TextBlock(row.id, style: row.kind._style, text: row.text));
        case NoteOtherRow():
          close();
          blocks.add(row.block);
      }
    }
    close();
    return NoteDocument(blocks);
  }

  /// The rows from [start] to [end], the first and the last cut to what lies
  /// between them.
  List<NoteLineRow> between(LinePlace start, LinePlace end) {
    final first = indexOf(start.line), last = indexOf(end.line);
    if (first < 0 || last < first) return const <NoteLineRow>[];
    return <NoteLineRow>[
      for (var i = first; i <= last; i++)
        switch (rows[i]) {
          final NoteTextLine line => line.copyWith(
            text: line.text.slice(i == first ? start.offset : 0, i == last ? end.offset : null),
          ),
          final other => other,
        },
    ];
  }

  /// The rows without what lies from [start] to [end]. What is left of the last
  /// line joins the first, which stays what it is.
  NoteLines without(LinePlace start, LinePlace end) {
    final first = indexOf(start.line), last = indexOf(end.line);
    if (first < 0 || last < first) return this;
    final from = rows[first], to = rows[last];
    if (from is! NoteTextLine || to is! NoteTextLine) return this;
    return NoteLines(<NoteLineRow>[
      ...rows.take(first),
      from.copyWith(text: from.text.slice(0, start.offset).followedBy(to.text.slice(end.offset))),
      ...rows.skip(last + 1),
    ]);
  }

  /// The rows with [added] put in at [at], and the place behind them. The first
  /// and last line of [added] join the line parted there; an empty line takes on
  /// what the first one is. The ids in [added] must be new.
  (NoteLines, LinePlace) inserting(LinePlace at, List<NoteLineRow> added, String Function() newId) {
    final index = indexOf(at.line);
    final here = index < 0 ? null : rows[index];
    if (added.isEmpty || here is! NoteTextLine) return (this, at);
    final (before, after) = here.text.split(at.offset);
    final parts = <NoteLineRow>[...added];
    final first = parts.first;
    if (first is NoteTextLine) {
      parts[0] = here.text.isEmpty
          ? first.copyWith(id: here.id)
          : here.copyWith(text: before.followedBy(first.text));
    } else {
      parts.insert(0, here.copyWith(text: before));
    }
    final LinePlace end;
    if (parts.last case final NoteTextLine last when parts.length > 1 || first is NoteTextLine) {
      end = (line: last.id, offset: last.text.length);
      parts.last = last.copyWith(text: last.text.followedBy(after));
    } else {
      final rest = here.copyWith(id: newId(), text: after);
      end = (line: rest.id, offset: 0);
      parts.add(rest);
    }
    return (NoteLines(<NoteLineRow>[...rows.take(index), ...parts, ...rows.skip(index + 1)]), end);
  }

  /// The rows with the lines [ids] changed by [change].
  NoteLines changing(Set<String> ids, NoteTextLine Function(NoteTextLine line) change) =>
      NoteLines(<NoteLineRow>[
        for (final row in rows) row is NoteTextLine && ids.contains(row.id) ? change(row) : row,
      ]);

  /// The words of [rows], one line after another.
  static String plainText(Iterable<NoteLineRow> rows) =>
      rows.whereType<NoteTextLine>().map((line) => line.text.text).join('\n');
}
