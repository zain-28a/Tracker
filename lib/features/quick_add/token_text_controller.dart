import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/quick_add/quick_add_token.dart';

/// A text controller that lights up the words in [tokens] behind the text.
///
/// The weight and size stay as they are, so nothing moves while a word lights
/// up, and the letters of an Arabic word keep their joins.
class TokenTextController extends TextEditingController {
  List<QuickAddToken> _tokens = const <QuickAddToken>[];

  /// The understood stretches of the present text, in order.
  List<QuickAddToken> get tokens => _tokens;
  set tokens(List<QuickAddToken> value) {
    _tokens = value;
    notifyListeners();
  }

  static final Paint _light = Paint()..color = AppColors.ink.withValues(alpha: 0.2);

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final text = this.text;
    // For a moment after an edit the tokens still describe the text before it.
    final fits = _tokens.every(
      (token) => token.end <= text.length && text.substring(token.start, token.end) == token.text,
    );
    if (_tokens.isEmpty || !fits) {
      return super.buildTextSpan(context: context, style: style, withComposing: withComposing);
    }
    final lit = TextStyle(background: _light);
    final spans = <TextSpan>[];
    var at = 0;
    for (final token in _tokens) {
      if (token.start > at) spans.add(TextSpan(text: text.substring(at, token.start)));
      spans.add(TextSpan(text: token.text, style: lit));
      at = token.end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    return TextSpan(style: style, children: spans);
  }
}
