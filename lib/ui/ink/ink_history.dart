import 'ink_stroke.dart';

/// One change to the list of strokes: a run of strokes replaced by another.
///
/// Both drawing and erasing come down to this, and it is its own inverse
/// with the two sides swapped.
class InkEdit {
  /// Replaces [removed], which starts at [start], with [added].
  const InkEdit({required this.start, required this.removed, required this.added});

  /// The smallest edit that turns [before] into [after]. Strokes are matched
  /// by identity, which is cheap and enough: edits reuse untouched strokes.
  factory InkEdit.between(List<InkStroke> before, List<InkStroke> after) {
    final shorter = before.length < after.length ? before.length : after.length;
    var start = 0;
    while (start < shorter && identical(before[start], after[start])) {
      start++;
    }
    var tail = 0;
    while (tail < shorter - start &&
        identical(before[before.length - 1 - tail], after[after.length - 1 - tail])) {
      tail++;
    }
    return InkEdit(
      start: start,
      removed: before.sublist(start, before.length - tail),
      added: after.sublist(start, after.length - tail),
    );
  }

  /// Where the change begins in the list.
  final int start;

  /// The strokes taken out.
  final List<InkStroke> removed;

  /// The strokes put in their place.
  final List<InkStroke> added;

  /// Whether the edit changes nothing.
  bool get isEmpty => removed.isEmpty && added.isEmpty;

  /// The edit that undoes this one.
  InkEdit get inverse => InkEdit(start: start, removed: added, added: removed);

  /// The strokes that are really gone or really new, leaving out those that
  /// only sit inside the replaced run.
  Iterable<InkStroke> get touched {
    final before = Set<InkStroke>.identity()..addAll(removed);
    final after = Set<InkStroke>.identity()..addAll(added);
    return <InkStroke>[
      ...removed.where((stroke) => !after.contains(stroke)),
      ...added.where((stroke) => !before.contains(stroke)),
    ];
  }

  /// Applies the edit to [strokes] and returns the new list.
  List<InkStroke> apply(List<InkStroke> strokes) => <InkStroke>[
    ...strokes.take(start),
    ...added,
    ...strokes.skip(start + removed.length),
  ];
}

/// The undo and redo stacks of a drawing, holding a bounded number of edits.
class InkHistory {
  /// Creates an empty history that remembers up to [limit] edits.
  InkHistory({this.limit = 200}) : assert(limit > 0);

  /// How many edits can be undone.
  final int limit;

  final List<InkEdit> _undo = <InkEdit>[];
  final List<InkEdit> _redo = <InkEdit>[];

  /// Whether there is an edit to undo.
  bool get canUndo => _undo.isNotEmpty;

  /// Whether there is an undone edit to bring back.
  bool get canRedo => _redo.isNotEmpty;

  /// Remembers an edit that was just made. Anything undone before is lost.
  void push(InkEdit edit) {
    if (edit.isEmpty) return;
    _redo.clear();
    _undo.add(edit);
    if (_undo.length > limit) _undo.removeAt(0);
  }

  /// Undoes the latest edit on [strokes]; `null` when there is none.
  List<InkStroke>? undo(List<InkStroke> strokes) {
    if (_undo.isEmpty) return null;
    final edit = _undo.removeLast();
    _redo.add(edit);
    return edit.inverse.apply(strokes);
  }

  /// Makes the latest undone edit again; `null` when there is none.
  List<InkStroke>? redo(List<InkStroke> strokes) {
    if (_redo.isEmpty) return null;
    final edit = _redo.removeLast();
    _undo.add(edit);
    return edit.apply(strokes);
  }

  /// Forgets everything.
  void clear() {
    _undo.clear();
    _redo.clear();
  }
}
