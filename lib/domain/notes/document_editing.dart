import 'note_block.dart';
import 'note_document.dart';
import 'styled_text.dart';

/// A place in the text of a document: in a text block, or in an item of a
/// checklist.
class NoteCaret {
  /// Creates a caret at [offset] in the block [blockId], and in its item
  /// [itemId] when that block is a checklist.
  const NoteCaret(this.blockId, this.offset, {this.itemId});

  /// The block.
  final String blockId;

  /// The checklist item, or `null` in a text block.
  final String? itemId;

  /// The position in the text, in UTF-16 units.
  final int offset;

  @override
  bool operator ==(Object other) =>
      other is NoteCaret &&
      other.blockId == blockId &&
      other.itemId == itemId &&
      other.offset == offset;

  @override
  int get hashCode => Object.hash(blockId, itemId, offset);

  @override
  String toString() => 'NoteCaret($blockId, $offset, item: $itemId)';
}

/// The result of an edit: the new document and where the caret goes.
class DocumentEdit {
  /// Creates a result.
  const DocumentEdit(this.document, this.caret);

  /// The document after the edit.
  final NoteDocument document;

  /// Where the caret is now.
  final NoteCaret caret;
}

/// The edits behind the Enter and Backspace keys and the style buttons.
///
/// `newId` makes the ids of new blocks and items. Where an edit does not
/// apply, the result is `null` and the caller does nothing.
extension DocumentEditing on NoteDocument {
  /// Enter: splits the paragraph or item at [caret] in two.
  ///
  /// In an empty list item it leaves the list instead. After the end of a
  /// heading comes a paragraph.
  DocumentEdit? splitAt(NoteCaret caret, String Function() newId) {
    switch (block(caret.blockId)) {
      case final TextBlock block:
        if (block.isListItem && block.text.isEmpty) return _asParagraph(block);
        final (before, after) = block.text.split(caret.offset);
        final next = TextBlock(
          newId(),
          style: block.style == TextBlockStyle.heading && after.isEmpty
              ? TextBlockStyle.paragraph
              : block.style,
          text: after,
        );
        return DocumentEdit(
          replacing(block.id, <NoteBlock>[block.copyWith(text: before), next]),
          NoteCaret(next.id, 0),
        );
      case final ChecklistBlock list:
        final index = _itemIndex(list, caret);
        if (index < 0) return null;
        final item = list.items[index];
        if (item.text.isEmpty) return _leaveList(list, index, newId);
        final (before, after) = item.text.split(caret.offset);
        // At the very start the new empty line goes above, so that the tick
        // stays with the words.
        final next = before.isEmpty ? ChecklistItem(newId()) : ChecklistItem(newId(), text: after);
        final edited = before.isEmpty
            ? list.inserting(index, next)
            : list.withItem(item.copyWith(text: before)).inserting(index + 1, next);
        return DocumentEdit(
          withBlock(edited),
          NoteCaret(list.id, 0, itemId: before.isEmpty ? item.id : next.id),
        );
      case ImageBlock() || InkBlock() || null:
        return null;
    }
  }

  /// Backspace with [caret] at the start of its text.
  ///
  /// The first press turns a heading or list item into a paragraph, and
  /// takes the first line out of a checklist. On a paragraph it joins the
  /// text to the one above. `null` at the top of the note and below a picture
  /// or drawing, which the caller may select instead.
  DocumentEdit? mergeBackward(NoteCaret caret, String Function() newId) {
    switch (block(caret.blockId)) {
      case final TextBlock block:
        if (block.style != TextBlockStyle.paragraph) return _asParagraph(block);
        final index = indexOf(block.id);
        return switch (index == 0 ? null : blocks[index - 1]) {
          final TextBlock above => DocumentEdit(
            without(block.id).withBlock(above.copyWith(text: above.text.followedBy(block.text))),
            NoteCaret(above.id, above.text.length),
          ),
          final ChecklistBlock above when above.items.isNotEmpty => _joinToItem(
            without(block.id),
            above,
            above.items.last,
            block.text,
          ),
          _ => null,
        };
      case final ChecklistBlock list:
        final index = _itemIndex(list, caret);
        if (index < 0) return null;
        if (index == 0) return _leaveList(list, 0, newId);
        final item = list.items[index];
        final shorter = list.without(item.id);
        return _joinToItem(withBlock(shorter), shorter, list.items[index - 1], item.text);
      case ImageBlock() || InkBlock() || null:
        return null;
    }
  }

  /// The document with the block [blockId] set in [style]. A checklist
  /// becomes one text block per item.
  NoteDocument withStyle(String blockId, TextBlockStyle style, String Function() newId) =>
      switch (block(blockId)) {
        final TextBlock block => withBlock(block.copyWith(style: style)),
        final ChecklistBlock list => replacing(blockId, <NoteBlock>[
          for (final item in list.items) TextBlock(newId(), style: style, text: item.text),
        ]),
        _ => this,
      };

  /// The document with the text block [blockId] turned into a checklist of
  /// one item. It joins a checklist directly above.
  NoteDocument withChecklist(String blockId, String Function() newId) {
    final block = this.block(blockId);
    if (block is! TextBlock) return this;
    final item = ChecklistItem(newId(), text: block.text);
    final index = indexOf(blockId);
    if (index > 0 && blocks[index - 1] is ChecklistBlock) {
      final above = blocks[index - 1] as ChecklistBlock;
      return without(blockId).withBlock(above.inserting(above.items.length, item));
    }
    return replacing(blockId, <NoteBlock>[
      ChecklistBlock(newId(), <ChecklistItem>[item]),
    ]);
  }

  static int _itemIndex(ChecklistBlock list, NoteCaret caret) =>
      caret.itemId == null ? -1 : list.indexOf(caret.itemId!);

  DocumentEdit _asParagraph(TextBlock block) => DocumentEdit(
    withBlock(block.copyWith(style: TextBlockStyle.paragraph)),
    NoteCaret(block.id, 0),
  );

  /// Turns the item at [index] into a paragraph between what was above and
  /// below it in [list].
  DocumentEdit _leaveList(ChecklistBlock list, int index, String Function() newId) {
    final above = list.items.sublist(0, index);
    final below = list.items.sublist(index + 1);
    final paragraph = TextBlock(newId(), text: list.items[index].text);
    return DocumentEdit(
      replacing(list.id, <NoteBlock>[
        if (above.isNotEmpty) ChecklistBlock(list.id, above),
        paragraph,
        if (below.isNotEmpty) ChecklistBlock(above.isEmpty ? list.id : newId(), below),
      ]),
      NoteCaret(paragraph.id, 0),
    );
  }

  static DocumentEdit _joinToItem(
    NoteDocument document,
    ChecklistBlock list,
    ChecklistItem item,
    StyledText text,
  ) => DocumentEdit(
    document.withBlock(list.withItem(item.copyWith(text: item.text.followedBy(text)))),
    NoteCaret(list.id, item.text.length, itemId: item.id),
  );
}
