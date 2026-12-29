import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/app_curves.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/motion/spring_controller.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';
import '../logic/analytics_period.dart';
import '../logic/analytics_text.dart';
import '../logic/period_controller.dart';

/// Chooses the period: its length on a segmented control, and the period
/// itself with an arrow on each side of its name. Time runs left to right in
/// both languages, so the left arrow always goes back.
class PeriodBar extends StatelessWidget {
  /// Creates the bar for [controller]. The caller rebuilds it on change.
  const PeriodBar({super.key, required this.controller});

  /// Holds the period.
  final PeriodController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = AnalyticsText.of(context);
    final period = controller.period;
    final kind = period.kind.name;
    final dates = text.dates(period, controller.today);
    final current = controller.isCurrent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SegmentedControl<PeriodKind>(
          segments: <Segment<PeriodKind>>[
            Segment(value: PeriodKind.day, label: l10n.analyticsPeriodDay),
            Segment(value: PeriodKind.week, label: l10n.analyticsPeriodWeek),
            Segment(value: PeriodKind.month, label: l10n.analyticsPeriodMonth),
            Segment(value: PeriodKind.year, label: l10n.analyticsPeriodYear),
          ],
          selected: period.kind,
          onChanged: controller.setKind,
        ),
        const SizedBox(height: AppSpacing.sm),
        GeometryLtr(
          child: Row(
            children: <Widget>[
              IconCircleButton(
                icon: const Flip(child: GlyphIcon(Glyph.chevron, size: 16)),
                semanticLabel: l10n.analyticsPreviousPeriod(kind),
                onPressed: controller.canGoBack ? controller.goBack : null,
              ),
              Expanded(
                child: ReadingDirection(
                  child: _SlidingLabel(
                    period: period,
                    step: controller.step,
                    title: current ? l10n.analyticsCurrentPeriod(kind) : dates,
                    subtitle: current ? dates : l10n.analyticsBackToCurrent(kind),
                    onPressed: current ? null : controller.goToCurrent,
                  ),
                ),
              ),
              IconCircleButton(
                icon: const GlyphIcon(Glyph.chevron, size: 16),
                semanticLabel: l10n.analyticsNextPeriod(kind),
                onPressed: controller.canGoForward ? controller.goForward : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Turns a left-to-right glyph the other way round.
class Flip extends StatelessWidget {
  /// Mirrors [child].
  const Flip({super.key, required this.child});

  /// The glyph.
  final Widget child;

  @override
  Widget build(BuildContext context) => Transform.flip(flipX: true, child: child);
}

/// The period's name. A new name slides in from the side time moved to while
/// the old one leaves on the other; a new length only cross-fades.
class _SlidingLabel extends StatefulWidget {
  const _SlidingLabel({
    required this.period,
    required this.step,
    required this.title,
    required this.subtitle,
    required this.onPressed,
  });

  final AnalyticsPeriod period;
  final int step;
  final String title;
  final String subtitle;
  final VoidCallback? onPressed;

  @override
  State<_SlidingLabel> createState() => _SlidingLabelState();
}

class _SlidingLabelState extends State<_SlidingLabel> with SingleTickerProviderStateMixin {
  late final SpringController _shift = SpringController(
    vsync: this,
    value: 1,
    spring: AppSprings.snappy,
  );
  _SlidingLabel? _old;

  @override
  void didUpdateWidget(_SlidingLabel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period == widget.period) return;
    _old = oldWidget;
    final policy = MotionPolicy.of(context);
    _shift
      ..jumpTo(0)
      ..animateTo(1, policy: policy);
  }

  @override
  void dispose() {
    _shift.dispose();
    super.dispose();
  }

  Widget _text(_SlidingLabel label) => Column(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Text(
        label.title,
        style: AppText.tileTitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      ),
      Text(
        label.subtitle,
        style: AppText.meta,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final slides = MotionPolicy.of(context).allowsSpatial;
    final label = AnimatedBuilder(
      animation: _shift,
      builder: (context, _) {
        final t = _shift.value.clamp(0.0, 1.0);
        final old = _old;
        final by = slides ? AppCurves.swapSlide * widget.step : 0.0;
        return Stack(
          alignment: Alignment.center,
          children: <Widget>[
            if (old != null && t < 0.3)
              ExcludeSemantics(
                child: Transform.translate(
                  offset: Offset(-by * t, 0),
                  child: Opacity(opacity: 1 - AppCurves.swapOut.transform(t), child: _text(old)),
                ),
              ),
            Transform.translate(
              offset: Offset(by * (1 - t), 0),
              child: Opacity(
                opacity: AppCurves.swapIn.transform(t),
                alwaysIncludeSemantics: true,
                child: _text(widget),
              ),
            ),
          ],
        );
      },
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
      child: Center(
        heightFactor: 1,
        child: widget.onPressed == null
            ? Semantics(liveRegion: true, child: label)
            : Pressable(onPressed: widget.onPressed, child: label),
      ),
    );
  }
}
