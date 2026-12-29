import 'package:flutter/widgets.dart';

import '../../../core/theme/app_typography.dart';
import 'tracker_mark.dart';

/// Draws a tracker's mark inside a square of [size]: its icon or letters in
/// [color], or its emoji in the emoji's own colours.
class TrackerGlyph extends StatelessWidget {
  /// Draws the mark stored as [iconKey].
  const TrackerGlyph({super.key, required this.iconKey, required this.size, required this.color});

  /// What the tracker stores (see [TrackerMark]).
  final String iconKey;

  /// The side of the square.
  final double size;

  /// The colour of an icon or of letters.
  final Color color;

  @override
  Widget build(BuildContext context) => switch (TrackerMark.parse(iconKey)) {
    IconMark(:final icon) => Icon(icon, size: size, color: color),
    // An emoji fills its em square, where an icon keeps a margin.
    EmojiMark(:final emoji) => _Fitted(
      emoji,
      size: size,
      style: TextStyle(fontSize: size * 0.86, height: 1.15, color: const Color(0xFFFFFFFF)),
    ),
    LettersMark(:final letters) => _Fitted(
      letters,
      size: size,
      style: AppText.weighted(
        AppText.rowTitle,
        FontWeight.w700,
      ).copyWith(fontSize: size * (letters.characters.length > 1 ? 0.76 : 0.92), color: color),
    ),
  };
}

class _Fitted extends StatelessWidget {
  const _Fitted(this.text, {required this.size, required this.style});

  final String text;
  final double size;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Center(
    widthFactor: 1,
    heightFactor: 1,
    child: SizedBox.square(
      dimension: size,
      // The disc around it does not grow with the text size, so neither may it.
      // Letters may be a little wider than an icon is.
      child: OverflowBox(
        maxWidth: size * 1.3,
        maxHeight: size * 1.5,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            style: style,
            maxLines: 1,
            softWrap: false,
            textScaler: TextScaler.noScaling,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
}
