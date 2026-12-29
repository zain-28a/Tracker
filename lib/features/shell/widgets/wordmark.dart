import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/glass/glass.dart';

/// The app's name in the top bar, drawn a touch taller than the font.
class Wordmark extends StatelessWidget {
  /// Creates the wordmark.
  const Wordmark({super.key});

  /// What it takes of the width of the top bar, with the margins of the bar and
  /// a gap.
  static const double room = 194;

  @override
  Widget build(BuildContext context) => Transform.scale(
    scaleY: AppText.wordmarkStretch,
    alignment: const Alignment(-1, 0.2),
    child: Text(
      context.l10n.appName,
      textDirection: TextDirection.ltr,
      // A logo, not reading text: it keeps its size inside a fixed bar.
      textScaler: TextScaler.noScaling,
      maxLines: 1,
      style: AppText.wordmark.copyWith(shadows: glassTextShadows),
    ),
  );
}
