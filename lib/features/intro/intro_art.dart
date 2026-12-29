import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';

/// The picture of one page of the introduction, drawn from the app's own
/// pieces.
class IntroArt extends StatelessWidget {
  /// The picture of [page], 0 to 2.
  const IntroArt({super.key, required this.page});

  /// The page.
  final int page;

  static const Color _blue = Color(0xFF6AA8FF);
  static const Color _green = Color(0xFF62D2A2);
  static const Color _amber = Color(0xFFF2B766);

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: switch (page) {
      0 => const GlowLine(height: 140),
      1 => _trackers(context),
      _ => const _Kept(),
    },
  );

  Widget _trackers(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final (name, color, value) in <(String, Color, double)>[
          (l10n.introExampleStudy, _blue, 0.75),
          (l10n.introExampleWater, _green, 0.5),
          (l10n.introExampleSport, _amber, 1),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.tileGap),
            child: DepthTile(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      ColorDot(color: color),
                      const SizedBox(width: AppSpacing.sm),
                      Text(name, style: AppText.rowTitle),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  GeometryLtr(
                    child: ProgressTrack(value: value, color: color),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A shield of light round a check: what is here stays here.
class _Kept extends StatelessWidget {
  const _Kept();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 180,
    child: DepthTile(
      hero: true,
      radius: AppRadii.sheet,
      child: CustomPaint(painter: _LockPainter()),
    ),
  );
}

/// A padlock of plain strokes.
class _LockPainter extends CustomPainter {
  const _LockPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..color = AppColors.ink;
    final body = Rect.fromCenter(center: c.translate(0, 14), width: 72, height: 54);
    canvas.drawRRect(RRect.fromRectAndRadius(body, const Radius.circular(14)), line);
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - 22, body.top)
        ..lineTo(c.dx - 22, body.top - 16)
        ..arcToPoint(Offset(c.dx + 22, body.top - 16), radius: const Radius.circular(22))
        ..lineTo(c.dx + 22, body.top),
      line,
    );
    canvas.drawCircle(body.center, 5, Paint()..color = AppColors.ink);
  }

  @override
  bool shouldRepaint(_LockPainter oldDelegate) => false;
}
