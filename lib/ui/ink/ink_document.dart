import '../../domain/models/json.dart';
import 'ink_stroke.dart';

/// What is printed on the page behind the ink.
enum InkBackground {
  /// Nothing.
  plain,

  /// Horizontal lines to write on.
  ruled,

  /// Squares.
  grid,

  /// A dot at each corner of the squares.
  dotted,
}

/// The content of one drawing area: an immutable value.
///
/// The page has a fixed size in its own units; a canvas fits the page's
/// width to its own, so a drawing made on a phone keeps its proportions on a
/// laptop. Strokes are ordered from the bottom up.
class InkDocument {
  /// Creates a document. [strokes] is copied.
  InkDocument({
    this.pageWidth = defaultPageWidth,
    this.pageHeight = defaultPageHeight,
    this.background = InkBackground.plain,
    Iterable<InkStroke> strokes = const <InkStroke>[],
  }) : strokes = List<InkStroke>.unmodifiable(strokes) {
    if (!_validSide(pageWidth)) throw ArgumentError.value(pageWidth, 'pageWidth');
    if (!_validSide(pageHeight)) throw ArgumentError.value(pageHeight, 'pageHeight');
  }

  /// Reads a document written by [toJson]. Throws [ModelFormatException].
  factory InkDocument.fromJson(Object? json, [String path = r'$']) {
    final reader = JsonReader.of(json, path);
    final version = reader.integer('v');
    if (version != formatVersion) {
      throw ModelFormatException('$path.v', 'version $version is not supported');
    }
    double side(String key) {
      final value = reader.number(key);
      if (!_validSide(value)) throw ModelFormatException('$path.$key', 'is out of range');
      return value;
    }

    final strokes = json is Map ? json['s'] ?? const <Object?>[] : const <Object?>[];
    if (strokes is! List) throw ModelFormatException('$path.s', 'expected a list');
    return InkDocument(
      pageWidth: side('w'),
      pageHeight: side('h'),
      background: reader.enumValue('bg', InkBackground.values),
      strokes: <InkStroke>[
        for (var i = 0; i < strokes.length; i++) InkStroke.fromJson(strokes[i], '$path.s[$i]'),
      ],
    );
  }

  /// The version written into the JSON form.
  static const int formatVersion = 1;

  /// The page width used when none is given.
  static const double defaultPageWidth = 400;

  /// The page height used when none is given.
  static const double defaultPageHeight = 560;

  static const double _maxSide = 100000;

  static bool _validSide(double side) => side >= 1 && side <= _maxSide;

  /// The width of the page, in page units.
  final double pageWidth;

  /// The height of the page, in page units.
  final double pageHeight;

  /// What is printed behind the ink.
  final InkBackground background;

  /// The strokes, bottom first. Unmodifiable.
  final List<InkStroke> strokes;

  /// Whether nothing has been drawn.
  bool get isEmpty => strokes.isEmpty;

  /// A copy with some values replaced.
  InkDocument copyWith({
    double? pageWidth,
    double? pageHeight,
    InkBackground? background,
    Iterable<InkStroke>? strokes,
  }) => InkDocument(
    pageWidth: pageWidth ?? this.pageWidth,
    pageHeight: pageHeight ?? this.pageHeight,
    background: background ?? this.background,
    strokes: strokes ?? this.strokes,
  );

  /// The JSON form, ready to be stored inside a note.
  JsonMap toJson() => <String, Object?>{
    'v': formatVersion,
    'w': pageWidth,
    'h': pageHeight,
    'bg': background.name,
    's': <JsonMap>[for (final stroke in strokes) stroke.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InkDocument &&
          other.pageWidth == pageWidth &&
          other.pageHeight == pageHeight &&
          other.background == background &&
          sameItems(other.strokes, strokes);

  @override
  int get hashCode => Object.hash(pageWidth, pageHeight, background, Object.hashAll(strokes));
}
