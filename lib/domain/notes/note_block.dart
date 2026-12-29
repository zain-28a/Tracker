import '../models/json.dart';
import 'styled_text.dart';

/// One piece of a note, in the order the note shows them.
///
/// Every block has an [id], unique in its note, that stays the same while
/// the block is edited or moved.
sealed class NoteBlock {
  const NoteBlock(this.id);

  /// Reads a block written by [toJson].
  factory NoteBlock.read(JsonReader json) {
    final id = json.string('id');
    return switch (json.string('type')) {
      'text' => TextBlock(
        id,
        style: json.enumValue('style', TextBlockStyle.values),
        text: StyledText.read(json.object('content')),
      ),
      'checklist' => ChecklistBlock(id, json.objects('items', ChecklistItem.read)),
      'image' => ImageBlock(
        id,
        imageId: json.string('imageId'),
        width: json.integer('width'),
        height: json.integer('height'),
        caption: json.optString('caption') ?? '',
        share: json.optNumber('share') ?? 1,
      ),
      'ink' => InkBlock(id, json.entries('drawing')),
      final type => throw ModelFormatException('${json.path}.type', 'unknown value "$type"'),
    };
  }

  /// The block's id.
  final String id;

  /// The words in the block, for search and previews; empty when it has
  /// none. Lines are separated by line feeds.
  String get plainText;

  /// Whether the block holds nothing the user made.
  bool get isBlank;

  /// The block as JSON.
  JsonMap toJson();
}

/// What kind of paragraph a [TextBlock] is.
enum TextBlockStyle {
  /// Running text.
  paragraph,

  /// A heading.
  heading,

  /// An item of a bulleted list.
  bullet,

  /// An item of a numbered list. The number is not stored; ask
  /// `NoteDocument.numberOf`.
  numbered,
}

/// A paragraph, heading or list item. Each item of a list is a block of its
/// own.
class TextBlock extends NoteBlock {
  /// Creates a text block.
  const TextBlock(super.id, {this.style = TextBlockStyle.paragraph, this.text = StyledText.empty});

  /// What kind of paragraph it is.
  final TextBlockStyle style;

  /// The text and its marks.
  final StyledText text;

  /// Whether it is an item of a list.
  bool get isListItem => style == TextBlockStyle.bullet || style == TextBlockStyle.numbered;

  @override
  String get plainText => text.text;

  @override
  bool get isBlank => text.text.trim().isEmpty;

  /// A copy with some values replaced.
  TextBlock copyWith({TextBlockStyle? style, StyledText? text}) =>
      TextBlock(id, style: style ?? this.style, text: text ?? this.text);

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'type': 'text',
    'style': style.name,
    'content': text.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is TextBlock && other.id == id && other.style == style && other.text == text;

  @override
  int get hashCode => Object.hash(id, style, text);
}

/// One line of a checklist.
class ChecklistItem {
  /// Creates an item.
  const ChecklistItem(this.id, {this.text = StyledText.empty, this.isDone = false});

  /// Reads an item written by [toJson].
  factory ChecklistItem.read(JsonReader json) => ChecklistItem(
    json.string('id'),
    text: StyledText.read(json.object('content')),
    isDone: json.optBoolean('done') ?? false,
  );

  /// The item's id, unique in its note.
  final String id;

  /// What there is to do.
  final StyledText text;

  /// Whether it is ticked.
  final bool isDone;

  /// A copy with some values replaced.
  ChecklistItem copyWith({StyledText? text, bool? isDone}) =>
      ChecklistItem(id, text: text ?? this.text, isDone: isDone ?? this.isDone);

  /// The item as JSON.
  JsonMap toJson() => <String, Object?>{'id': id, 'content': text.toJson(), 'done': isDone};

  @override
  bool operator ==(Object other) =>
      other is ChecklistItem && other.id == id && other.text == text && other.isDone == isDone;

  @override
  int get hashCode => Object.hash(id, text, isDone);
}

/// A list of things to tick off.
class ChecklistBlock extends NoteBlock {
  /// Creates a checklist.
  ChecklistBlock(super.id, Iterable<ChecklistItem> items)
    : items = List<ChecklistItem>.unmodifiable(items);

  /// The items, in order.
  final List<ChecklistItem> items;

  /// How many items are ticked.
  int get doneCount => items.where((item) => item.isDone).length;

  /// Where the item [itemId] is, or -1.
  int indexOf(String itemId) => items.indexWhere((item) => item.id == itemId);

  /// The list with [item] in place of the one with its id.
  ChecklistBlock withItem(ChecklistItem item) => ChecklistBlock(id, <ChecklistItem>[
    for (final other in items) other.id == item.id ? item : other,
  ]);

  /// The list with the item [itemId] ticked, or not, the other way round.
  ChecklistBlock toggled(String itemId) => ChecklistBlock(id, <ChecklistItem>[
    for (final item in items) item.id == itemId ? item.copyWith(isDone: !item.isDone) : item,
  ]);

  /// The list with [item] put in at [index].
  ChecklistBlock inserting(int index, ChecklistItem item) =>
      ChecklistBlock(id, <ChecklistItem>[...items]..insert(index.clamp(0, items.length), item));

  /// The list without the item [itemId].
  ChecklistBlock without(String itemId) => ChecklistBlock(id, <ChecklistItem>[
    for (final item in items)
      if (item.id != itemId) item,
  ]);

  /// The list with the item [itemId] moved to [index], counted without it.
  ChecklistBlock moving(String itemId, int index) {
    final from = indexOf(itemId);
    return from < 0 ? this : without(itemId).inserting(index, items[from]);
  }

  @override
  String get plainText => items.map((item) => item.text.text).join('\n');

  @override
  bool get isBlank => items.every((item) => item.text.text.trim().isEmpty);

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'type': 'checklist',
    'items': <JsonMap>[for (final item in items) item.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      other is ChecklistBlock && other.id == id && sameItems(other.items, items);

  @override
  int get hashCode => Object.hash(id, Object.hashAll(items));
}

/// A picture. The block holds only a reference; the picture itself is stored
/// elsewhere under [imageId].
class ImageBlock extends NoteBlock {
  /// Creates an image block.
  const ImageBlock(
    super.id, {
    required this.imageId,
    required this.width,
    required this.height,
    this.caption = '',
    double share = 1,
  }) : share = share < leastShare
           ? leastShare
           : share > 1
           ? 1
           : share;

  /// A picture is never shown narrower than this part of the text.
  static const double leastShare = 0.2;

  /// The key of the stored picture.
  final String imageId;

  /// The picture's width in pixels, so its place can be laid out before it
  /// has loaded.
  final int width;

  /// The picture's height in pixels.
  final int height;

  /// The part of the width of the text it takes, from [leastShare] to 1.
  final double share;

  /// The width against the height.
  double get aspectRatio => width > 0 && height > 0 ? width / height : 1;

  /// A line under the picture; empty when there is none.
  final String caption;

  @override
  String get plainText => caption;

  @override
  bool get isBlank => false;

  /// A copy with another caption.
  ImageBlock withCaption(String caption) => ImageBlock(
    id,
    imageId: imageId,
    width: width,
    height: height,
    caption: caption,
    share: share,
  );

  /// A copy that takes another part of the width.
  ImageBlock withShare(double share) => ImageBlock(
    id,
    imageId: imageId,
    width: width,
    height: height,
    caption: caption,
    share: share,
  );

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'type': 'image',
    'imageId': imageId,
    'width': width,
    'height': height,
    'caption': caption,
    if (share != 1) 'share': share,
  };

  @override
  bool operator ==(Object other) =>
      other is ImageBlock &&
      other.id == id &&
      other.imageId == imageId &&
      other.width == width &&
      other.height == height &&
      other.caption == caption &&
      other.share == share;

  @override
  int get hashCode => Object.hash(id, imageId, width, height, caption, share);
}

/// A drawing. What is in [drawing] belongs to the ink engine: notes store it
/// and hand it back without looking inside.
class InkBlock extends NoteBlock {
  /// Creates an ink block. [drawing] must be plain JSON and must not be
  /// changed afterwards. Leave it empty until there is a first stroke: an
  /// empty map is what tells an untouched drawing area.
  const InkBlock(super.id, [this.drawing = const <String, Object?>{}]);

  /// The ink engine's own JSON.
  final JsonMap drawing;

  @override
  String get plainText => '';

  @override
  bool get isBlank => drawing.isEmpty;

  @override
  JsonMap toJson() => <String, Object?>{'id': id, 'type': 'ink', 'drawing': drawing};

  @override
  bool operator ==(Object other) =>
      other is InkBlock && other.id == id && sameJson(other.drawing, drawing);

  @override
  int get hashCode => Object.hash(id, drawing.length);
}
