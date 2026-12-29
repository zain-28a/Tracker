import 'package:flutter/widgets.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../ui/controls/controls.dart';
import 'reveal.dart';

/// A part of the form: a heading, a tile and, when something is wrong with
/// it, a sentence under the tile.
class EditorSection extends StatelessWidget {
  /// Creates a section around [child], which pads itself.
  const EditorSection({super.key, this.title, required this.child, this.error, this.hero = false});

  /// The quiet heading above the tile.
  final String? title;

  /// What sits on the tile.
  final Widget child;

  /// What is wrong, if anything.
  final String? error;

  /// Uses the one brighter tile of the screen.
  final bool hero;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      if (title != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.tilePadding,
            0,
            AppSpacing.tilePadding,
            AppSpacing.sm,
          ),
          child: Semantics(header: true, child: Text(title!, style: AppText.caption)),
        ),
      DepthTile(hero: hero, padding: EdgeInsets.zero, clipContent: true, child: child),
      ErrorLine(error),
    ],
  );
}

/// A sentence about a mistake, in white so that it stands out from the muted
/// explanations; it opens and closes in place.
class ErrorLine extends StatelessWidget {
  /// Shows [text], or nothing when it is `null`.
  const ErrorLine(this.text, {super.key, this.inset = AppSpacing.tilePadding});

  /// The sentence.
  final String? text;

  /// The space at the sides.
  final double inset;

  @override
  Widget build(BuildContext context) => Reveal(
    child: text == null
        ? null
        : Padding(
            padding: EdgeInsets.fromLTRB(inset, AppSpacing.sm, inset, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Padding(padding: EdgeInsets.only(top: 1), child: _Mark()),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      text!,
                      style: AppText.weighted(
                        AppText.caption,
                        FontWeight.w500,
                      ).copyWith(color: AppColors.ink),
                    ),
                  ),
                ),
              ],
            ),
          ),
  );
}

/// A small white disc with an exclamation bar.
class _Mark extends StatelessWidget {
  const _Mark();

  @override
  Widget build(BuildContext context) =>
      const SizedBox.square(dimension: 15, child: CustomPaint(painter: _MarkPainter()));
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, size.width / 2, Paint()..color = AppColors.ink);
    final bar = Paint()
      ..color = AppColors.onWhite
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c.translate(0, -3.6), c.translate(0, 0.8), bar);
    canvas.drawCircle(c.translate(0, 3.8), 1.1, Paint()..color = AppColors.onWhite);
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}

/// The hairline between the parts of a tile, inset like the rows of a
/// grouped list.
class SectionRule extends StatelessWidget {
  /// Creates a hairline.
  const SectionRule({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsetsDirectional.only(start: AppSpacing.tilePadding),
    child: SizedBox(
      height: 1,
      width: double.infinity,
      child: ColoredBox(color: AppColors.hairline),
    ),
  );
}

/// A sentence that says what the choices above it mean.
class PreviewText extends StatelessWidget {
  /// Shows [text], or nothing when it is `null`.
  const PreviewText(this.text, {super.key});

  /// The sentence.
  final String? text;

  @override
  Widget build(BuildContext context) => Reveal(
    child: text == null
        ? null
        : Semantics(
            liveRegion: true,
            child: SizedBox(
              width: double.infinity,
              child: Text(text!, style: AppText.body),
            ),
          ),
  );
}
