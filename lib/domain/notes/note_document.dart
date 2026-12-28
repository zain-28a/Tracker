import '../models/json.dart';
import 'note_block.dart';

/// The body of a note: its blocks in order. Immutable; every change returns
/// a new document. Edits that follow the keyboard (Enter, Backspace) are in
/// `document_editing.dart`.
class NoteDocument {
  /// Creates a document of [blocks].
  NoteDocument([Iterable<NoteBlock> blocks = const <NoteBlock>[]])
    : blocks = List<NoteBlock>.unmodifiable(blocks);

  /// The blocks, in order.
  final List<NoteBlock> blocks;

  /// Whether nothing has been written, drawn or added.
  bool get isBlank => blocks.every((block) => block.isBlank);

  /// Where the block [id] is, or -1.
  int indexOf(String id) => blocks.indexWhere((block) => block.id == id);

  /// The block [id], or `null`.
  NoteBlock? block(String id) {
    final index = indexOf(id);
    return index < 0 ? null : blocks[index];
  }

  /// The document with [block] in place of the one with its id.
  NoteDocument withBlock(NoteBlock block) => replacing(block.id, <NoteBlock>[block]);

  /// The document with [replacements] in place of the block [id].
  NoteDocument replacing(String id, Iterable<NoteBlock> replacements) => NoteDocument(<NoteBlock>[
    for (final block in blocks)
      if (block.id == id) ...replacements else block,
  ]);

  /// The document with [block] put in at [index].
  NoteDocument inserting(int index, NoteBlock block) =>
      NoteDocument(<NoteBlock>[...blocks]..insert(index.clamp(0, blocks.length), block));

  /// The document without the block [id].
  NoteDocument without(String id) => replacing(id, const <NoteBlock>[]);

  /// The document with the block [id] moved to [index], counted without it.
  NoteDocument moving(String id, int index) {
    final block = this.block(id);
    return block == null ? this : without(id).inserting(index, block);
  }

  /// The number to show before the numbered item [id], or `null` when it is
  /// not one. Numbering starts again after any other block.
  int? numberOf(String id) {
    var number = 0;
    for (final block in blocks) {
      final isNumbered = block is TextBlock && block.style == TextBlockStyle.numbered;
      number = isNumbered ? number + 1 : 0;
      if (block.id == id) return isNumbered ? number : null;
    }
    return null;
  }

  /// All the words, one block after another, separated by line feeds.
  String get plainText =>
      blocks.map((block) => block.plainText).where((text) => text.isNotEmpty).join('\n');

  /// The keys of the pictures in the document. A stored picture that no note
  /// names any more can be removed.
  Set<String> get imageIds => <String>{
    for (final block in blocks)
      if (block is ImageBlock) block.imageId,
  };

  /// The document as JSON: the list of its blocks.
  List<JsonMap> toJson() => <JsonMap>[for (final block in blocks) block.toJson()];

  @override
  bool operator ==(Object other) => other is NoteDocument && sameItems(other.blocks, blocks);

  @override
  int get hashCode => Object.hashAll(blocks);
}
