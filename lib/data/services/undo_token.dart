/// Lets a delete be taken back. A delete returns one; the undo toast holds
/// it for its few seconds and calls [undo] when the user taps "Undo".
///
/// The deleted records stay in the "recently deleted" list for 30 days
/// whether or not the token is used.
class UndoToken {
  /// Creates a token that runs [restore] when undone.
  UndoToken(Future<void> Function() restore) : _restore = restore;

  final Future<void> Function() _restore;
  bool _used = false;

  /// Whether [undo] has already run.
  bool get isUsed => _used;

  /// Restores what was deleted. Calling it again does nothing.
  Future<void> undo() async {
    if (_used) return;
    _used = true;
    await _restore();
  }
}
