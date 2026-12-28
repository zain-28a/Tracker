import 'quick_add_token.dart';

final RegExp _spaces = RegExp(r'\s+');

/// Marks that only held a removed phrase in place.
const String _separators = r'[\s,،;؛:\-–—|/]';
final RegExp _leading = RegExp('^$_separators+');
final RegExp _trailing = RegExp('$_separators+\$');

/// Joining words left alone between two removed phrases.
const Set<String> _orphans = <String>{'and', 'و', '&', 'at', 'on', '.'};

/// What is left of [input] once the [tokens], in order, are taken out.
///
/// Only the seams are tidied: the punctuation and the joining words that
/// were there for the removed phrase go with it, the user's own wording and
/// punctuation stay.
String remainingTitle(String input, List<QuickAddToken> tokens) {
  final pieces = <String>[];
  var from = 0;
  for (var i = 0; i <= tokens.length; i++) {
    final to = i < tokens.length ? tokens[i].start : input.length;
    var piece = input.substring(from, to);
    if (i < tokens.length) piece = piece.replaceFirst(_trailing, '');
    if (i > 0) piece = piece.replaceFirst(_leading, '');
    piece = piece.trim();
    final isOrphan = i > 0 && _orphans.contains(piece.toLowerCase());
    if (piece.isNotEmpty && !isOrphan) pieces.add(piece);
    if (i < tokens.length) from = tokens[i].end;
  }
  return pieces.join(' ').replaceAll(_spaces, ' ').trim();
}
