import 'package:flutter/foundation.dart';

/// The order of a list of notes. Pinned notes come first in each.
enum NoteSort {
  /// Latest edited first.
  edited,

  /// Latest created first.
  created,

  /// By title.
  title,
}

/// How the notes were left: the look of the library and the tools of the pen.
/// Changed by using them, not on the settings screen.
@immutable
class NoteSettings {
  /// Creates settings; `null` tools are the ones the ink engine begins with.
  const NoteSettings({
    this.asList = false,
    this.sort = NoteSort.edited,
    this.stylusSeen = false,
    this.fingerScrolls,
    this.penColor,
    this.penWidth,
    this.highlighterColor,
    this.highlighterWidth,
    this.erasesStrokes = false,
    this.eraserWidth,
  });

  /// Reads settings written by [toMap]. Damaged values fall back.
  factory NoteSettings.fromMap(Object? value) {
    if (value is! Map) return const NoteSettings();
    double? width(String key) => switch (value[key]) {
      final num width when width > 0 && width < 200 => width.toDouble(),
      _ => null,
    };
    int? color(String key) => value[key] is int ? value[key] as int : null;
    return NoteSettings(
      asList: value['asList'] == true,
      sort: NoteSort.values.asNameMap()[value['sort']] ?? NoteSort.edited,
      stylusSeen: value['stylusSeen'] == true,
      fingerScrolls: value['fingerScrolls'] is bool ? value['fingerScrolls'] as bool : null,
      penColor: color('penColor'),
      penWidth: width('penWidth'),
      highlighterColor: color('highlighterColor'),
      highlighterWidth: width('highlighterWidth'),
      erasesStrokes: value['erasesStrokes'] == true,
      eraserWidth: width('eraserWidth'),
    );
  }

  /// Whether the library shows rows rather than sheets of paper.
  final bool asList;

  /// The order of the library.
  final NoteSort sort;

  /// Whether a stylus was ever used here. From then on a finger scrolls.
  final bool stylusSeen;

  /// The user's word on whether a finger scrolls while drawing; `null` leaves
  /// it to [stylusSeen].
  final bool? fingerScrolls;

  /// The colour of the pen, 0xAARRGGBB.
  final int? penColor;

  /// The width of the pen, in page units.
  final double? penWidth;

  /// The colour of the highlighter.
  final int? highlighterColor;

  /// The width of the highlighter, in page units.
  final double? highlighterWidth;

  /// Whether the eraser takes whole strokes.
  final bool erasesStrokes;

  /// The width of the eraser, in screen pixels.
  final double? eraserWidth;

  /// A copy with the library's look replaced.
  NoteSettings withLibrary({bool? asList, NoteSort? sort}) => NoteSettings(
    asList: asList ?? this.asList,
    sort: sort ?? this.sort,
    stylusSeen: stylusSeen,
    fingerScrolls: fingerScrolls,
    penColor: penColor,
    penWidth: penWidth,
    highlighterColor: highlighterColor,
    highlighterWidth: highlighterWidth,
    erasesStrokes: erasesStrokes,
    eraserWidth: eraserWidth,
  );

  /// A JSON-safe map.
  Map<String, Object?> toMap() => <String, Object?>{
    'asList': asList,
    'sort': sort.name,
    'stylusSeen': stylusSeen,
    'fingerScrolls': fingerScrolls,
    'penColor': penColor,
    'penWidth': penWidth,
    'highlighterColor': highlighterColor,
    'highlighterWidth': highlighterWidth,
    'erasesStrokes': erasesStrokes,
    'eraserWidth': eraserWidth,
  };

  @override
  bool operator ==(Object other) => other is NoteSettings && mapEquals(other.toMap(), toMap());

  @override
  int get hashCode => Object.hash(asList, sort, stylusSeen, penColor, penWidth);
}
