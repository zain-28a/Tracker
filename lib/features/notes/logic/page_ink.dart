import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../domain/models/json.dart';
import '../../../ui/ink/ink.dart';
import 'sheet_lines.dart';

/// The stored form of the ink over a page: for each line or picture the
/// strokes that stand on it, measured from its top left corner in sheet units.
///
/// `{"v": 1, "text": 1.0, "on": {"<id>": [stroke, ...]}}`, where a stroke is
/// that of an ink drawing and `text` is the size of the text it was drawn over.
class PageInkForm {
  /// Creates the form.
  const PageInkForm({this.textScale = 1, this.strokes = const <String, List<InkStroke>>{}});

  /// Reads what [toJson] wrote. Throws a [ModelFormatException], also for a form
  /// of a newer version.
  factory PageInkForm.fromJson(JsonMap json) {
    if (json.isEmpty) return const PageInkForm();
    final reader = JsonReader(json, 'inkOver');
    final version = reader.integer('v');
    if (version != formatVersion) {
      throw ModelFormatException('inkOver.v', 'version $version is not supported');
    }
    return PageInkForm(
      textScale: (reader.optNumber('text') ?? 1).clamp(0.5, 4).toDouble(),
      strokes: <String, List<InkStroke>>{
        for (final MapEntry(key: id, value: strokes) in reader.entries('on').entries)
          if (strokes is List)
            id: <InkStroke>[
              for (final (i, stroke) in strokes.indexed)
                InkStroke.fromJson(stroke, 'inkOver.on.$id[$i]'),
            ]
          else
            id: throw ModelFormatException('inkOver.on.$id', 'expected a list'),
      },
    );
  }

  /// The version written into the JSON form.
  static const int formatVersion = 1;

  /// How large the text was when it was first drawn over, against the usual.
  final double textScale;

  /// The strokes by the id of what they stand on.
  final Map<String, List<InkStroke>> strokes;

  /// The JSON form; empty when there are no strokes.
  JsonMap toJson() => strokes.isEmpty
      ? const <String, Object?>{}
      : <String, Object?>{
          'v': formatVersion,
          'text': textScale,
          'on': <String, Object?>{
            for (final MapEntry(key: id, value: strokes) in strokes.entries)
              id: <JsonMap>[for (final stroke in strokes) stroke.toJson()],
          },
        };
}

/// The ink over the text and the pictures of an open note.
///
/// One transparent drawing lies over the whole sheet. Each stroke in it stands
/// on the line or picture it was drawn on and is carried along when that moves.
class PageInk {
  /// Opens the ink stored as [source] over [lines].
  factory PageInk(JsonMap source, SheetLines lines) {
    try {
      return PageInk._(source, lines, PageInkForm.fromJson(source), isUnreadable: false);
    } on ModelFormatException {
      return PageInk._(source, lines, const PageInkForm(), isUnreadable: true);
    }
  }

  PageInk._(this._source, this.lines, PageInkForm form, {required this.isUnreadable})
    : _textScale = form.textScale {
    ink =
        InkController.over(
            document: InkDocument(
              pageHeight: _height,
              strokes: <InkStroke>[
                for (final MapEntry(key: id, value: strokes) in form.strokes.entries)
                  for (final stroke in strokes) stroke.handedTo(id),
              ],
            ),
            place: () => lines.origin,
          )
          ..anchoring = _anchored
          ..placing = _placed
          ..arranging = _arranged;
  }

  /// The sheet has no end: this is longer than any note.
  static const double _height = 100000;

  /// The id that stands for this ink among the drawings of the note.
  static const String id = 'inkOver';

  /// How far below its top the middle of a tall stroke may be taken to be. What
  /// it stands on is then never far below the screen while it is in view.
  static const double _reach = 120;

  /// What is drawn within this time of the last stroke, and close to it, stands
  /// on the same thing: the letters of a word must not part.
  static const Duration _breath = Duration(seconds: 2);
  static const double _near = 14;

  final JsonMap _source;

  /// Where everything on the sheet is.
  final SheetLines lines;

  /// The drawing.
  late final InkController ink;

  /// Whether it was made by a newer version. It is then neither shown nor
  /// changed.
  final bool isUnreadable;

  double _textScale;
  bool _disposed = false;

  /// Whether the strokes are only being moved along with the text: nothing to
  /// store.
  bool isCarrying = false;

  /// The strokes, in the order they lie.
  List<InkStroke> get strokes => ink.document.value.strokes;

  /// Whether nothing is drawn over the page.
  bool get isEmpty => strokes.isEmpty;

  /// The size of the text under the ink against the usual, or `null` when there
  /// is no ink. It stays as it was at the first stroke, so that the text keeps
  /// its line breaks under the ink on every screen.
  double? get textScale => isEmpty ? null : _textScale;

  /// The size of the text on this device: what the first stroke will note.
  double presentTextScale = 1;

  // Keeping up with the text.

  List<InkStroke>? _from, _to;
  Map<String, int>? _by;

  static InkStroke _carried(InkStroke stroke, Map<String, int> tops) =>
      switch (tops[stroke.anchor]) {
        final int top => stroke.carriedTo(top),
        null => stroke,
      };

  InkStroke _placed(InkStroke stroke) => _carried(stroke, lines.tops);

  List<InkStroke> _arranged(List<InkStroke> strokes) {
    final tops = lines.tops;
    if (identical(strokes, _from) && identical(tops, _by)) return _to!;
    var moved = false;
    final result = <InkStroke>[
      for (final stroke in strokes)
        () {
          final carried = _carried(stroke, tops);
          moved = moved || !identical(carried, stroke);
          return carried;
        }(),
    ];
    _from = strokes;
    _by = tops;
    _to = moved ? result : strokes;
    if (moved && identical(strokes, this.strokes)) {
      // The frame being painted has them where they belong; the drawing itself
      // follows once it is done.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (_disposed || !identical(strokes, this.strokes) || !identical(result, _to)) return;
        _from = result;
        _carry(result);
      });
    }
    return _to!;
  }

  void _carry(List<InkStroke> strokes) {
    isCarrying = true;
    ink.replaceStrokes(strokes);
    isCarrying = false;
  }

  List<InkStroke> get _current => strokes.map(_placed).toList();

  /// Puts back the strokes as they were at an earlier step.
  void restore(List<InkStroke> strokes) => ink.replaceStrokes(strokes);

  // What a stroke stands on.

  String? _lastAnchor;
  Rect? _lastDrawn;
  final Stopwatch _sinceLast = Stopwatch();

  List<InkStroke> _anchored(List<InkStroke> strokes) {
    final fresh = strokes.where((stroke) => stroke.anchor == null).toList();
    if (fresh.isEmpty) return strokes;
    if (isEmpty) _textScale = presentTextScale;
    final area = fresh
        .map((stroke) => Rect.fromLTRB(stroke.left, stroke.top, stroke.right, stroke.bottom))
        .reduce((a, b) => a.expandToInclude(b));
    final goesOn =
        _lastAnchor != null &&
        lines.tops.containsKey(_lastAnchor) &&
        _sinceLast.isRunning &&
        _sinceLast.elapsed < _breath &&
        _lastDrawn!.inflate(_near).overlaps(area.inflate(0.5));
    final anchor = goesOn ? _lastAnchor! : _under(area);
    _lastAnchor = anchor;
    _lastDrawn = goesOn ? _lastDrawn!.expandToInclude(area) : area;
    _sinceLast
      ..reset()
      ..start();
    final top = lines.tops[anchor] ?? 0;
    return <InkStroke>[
      for (final stroke in strokes) stroke.anchor == null ? stroke.anchoredTo(anchor, top) : stroke,
    ];
  }

  String _under(Rect area) =>
      lines
          .itemAt(math.min(area.center.dy, area.top + _reach), where: (item) => item.holdsInk)
          ?.id ??
      lines.items.firstOrNull?.id ??
      '';

  /// The strokes on [from] go over to [to], which has taken its place.
  void handOver(String from, String to) {
    if (from == to || !strokes.any((stroke) => stroke.anchor == from)) return;
    ink.replaceStrokes(<InkStroke>[
      for (final stroke in strokes) stroke.anchor == from ? stroke.handedTo(to) : stroke,
    ]);
  }

  /// What [id] shows has become [scale] times as large, around the middle of
  /// its upper edge: so do the strokes on it.
  void resizeOn(String id, double scale) {
    final top = lines.tops[id];
    if (top == null || !strokes.any((stroke) => stroke.anchor == id)) return;
    final pivot = Offset(InkDocument.defaultPageWidth / 2, top * InkStroke.quantum + pictureGap);
    ink.replaceStrokes(<InkStroke>[
      for (final stroke in _current)
        stroke.anchor == id
            ? stroke.transformed(scale: scale, pivot: pivot).anchoredTo(id, top)
            : stroke,
    ]);
  }

  /// The space above a picture.
  static const double pictureGap = 8;

  /// The end of the line [from] has become the line [to] below it. What was
  /// drawn on that part goes with it, once both have been laid out.
  void part(String from, String to) {
    if (!strokes.any((stroke) => stroke.anchor == from)) return;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        final tops = lines.tops;
        if (_disposed || !tops.containsKey(from) || !tops.containsKey(to)) return;
        final end = lines.topOf(from)! + lines.heightOf(from);
        _carry(<InkStroke>[
          for (final stroke in _current)
            stroke.anchor == from && (stroke.top + stroke.bottom) / 2 >= end
                ? stroke.anchoredTo(to, tops[to]!)
                : stroke,
        ]);
      })
      ..ensureVisualUpdate();
  }

  /// Finds a new hold for strokes whose line is gone: the nearest one above, as
  /// things stood in [before]. The ink itself stays where it is.
  void reattach(List<SheetItem> before) {
    final tops = lines.tops;
    if (strokes.every((stroke) => tops.containsKey(stroke.anchor))) return;
    final holds = <String>{
      for (final item in lines.items)
        if (item.holdsInk) item.id,
    };
    if (holds.isEmpty) return;
    final instead = <String, String?>{};
    String? above;
    for (final item in before) {
      if (holds.contains(item.id)) above = item.id;
      instead[item.id] = above;
    }
    ink.replaceStrokes(<InkStroke>[
      for (final stroke in strokes)
        if (tops.containsKey(stroke.anchor))
          stroke
        else if (instead[stroke.anchor] case final hold?)
          stroke.anchoredTo(hold, tops[hold]!)
        else
          stroke.handedTo(holds.first),
    ]);
  }

  /// What is stored.
  JsonMap toJson() {
    if (isUnreadable) return _source;
    final byAnchor = <String, List<InkStroke>>{};
    for (final stroke in strokes) {
      (byAnchor[stroke.anchor ?? ''] ??= <InkStroke>[]).add(stroke.fromAnchor);
    }
    return PageInkForm(textScale: _textScale, strokes: byAnchor).toJson();
  }

  /// Lets go of the drawing.
  void dispose() {
    _disposed = true;
    ink.dispose();
  }
}
