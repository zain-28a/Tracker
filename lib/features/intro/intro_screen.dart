import 'package:flutter/material.dart' show Material, MaterialType;
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/app_curves.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';
import 'intro_art.dart';

/// Three pages that say what the app is, swiped or stepped through, and
/// skipped at any time. They run left to right in both languages, like the
/// main screens.
class IntroScreen extends StatefulWidget {
  /// Creates the introduction.
  const IntroScreen({super.key, required this.onDone});

  /// Called when the user has finished or skipped.
  final VoidCallback onDone;

  /// How many pages there are.
  static const int pages = 3;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  bool get _last => _page == IntroScreen.pages - 1;

  void _go(int page) {
    final policy = MotionPolicy.of(context);
    if (policy.allowsSpatial) {
      _controller.animateToPage(page, duration: AppDurations.page, curve: AppCurves.standard);
    } else {
      _controller.jumpToPage(page);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titles = <(String, String)>[
      (l10n.introDayTitle, l10n.introDayBody),
      (l10n.introTrackTitle, l10n.introTrackBody),
      (l10n.introOwnTitle, l10n.introOwnBody),
    ];
    return PopScope(
      // Back turns a page back, and leaves the app from the first.
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(_page - 1);
      },
      child: Material(
        type: MaterialType.canvas,
        color: AppColors.black,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: <Widget>[
                  GeometryLtr(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.sm,
                        AppSpacing.sm,
                        AppSpacing.sm,
                        0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: <Widget>[
                          GhostButton(
                            label: l10n.introSkip,
                            onPressed: widget.onDone,
                            compact: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: GeometryLtr(
                      child: PageView(
                        controller: _controller,
                        onPageChanged: (page) {
                          FeedbackScope.of(context).play(FeedbackToken.selection);
                          setState(() => _page = page);
                        },
                        children: <Widget>[
                          for (final (i, (title, body)) in titles.indexed)
                            ReadingDirection(
                              child: _IntroPage(
                                art: IntroArt(page: i),
                                title: title,
                                body: body,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Semantics(
                    label: l10n.introPage(_page + 1, IntroScreen.pages),
                    child: GeometryLtr(child: _Dots(controller: _controller)),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: PrimaryButton(
                      label: _last ? l10n.introStart : l10n.introNext,
                      onPressed: _last ? widget.onDone : () => _go(_page + 1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({required this.art, required this.title, required this.body});

  final Widget art;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    // A short screen or large text scrolls rather than overflows.
    builder: (context, constraints) => SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(height: 260, child: Center(child: art)),
            const SizedBox(height: AppSpacing.xxl),
            Text(title, style: AppText.title, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            Text(body, style: AppText.body, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    ),
  );
}

/// The page dots; the open one is a short bar that slides with the finger.
class _Dots extends StatelessWidget {
  const _Dots({required this.controller});

  final PageController controller;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(IntroScreen.pages * 18.0, 8), painter: _DotsPainter(controller));
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.controller) : super(repaint: controller);

  final PageController controller;

  @override
  void paint(Canvas canvas, Size size) {
    final page = controller.hasClients && controller.position.haveDimensions
        ? (controller.page ?? 0).clamp(0.0, IntroScreen.pages - 1.0)
        : 0.0;
    final y = size.height / 2;
    for (var i = 0; i < IntroScreen.pages; i++) {
      canvas.drawCircle(Offset(9 + 18.0 * i, y), 3, Paint()..color = const Color(0x40FFFFFF));
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(9 + 18 * page, y), width: 16, height: 6),
        const Radius.circular(3),
      ),
      Paint()..color = AppColors.ink,
    );
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) => oldDelegate.controller != controller;
}
