import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/health/health_data.dart';
import '../../ui/charts/charts.dart';
import '../../ui/controls/controls.dart';
import '../../ui/glass/glass.dart';
import '../analytics/widgets/analytics_layout.dart';
import '../analytics/widgets/period_bar.dart' show Flip;
import '../shell/shell_metrics.dart';
import 'health_controller.dart';
import 'health_note.dart';
import 'health_text.dart';

/// The last seven days of sleep and heart rate: a chart of each and the days
/// under it.
class HealthScreen extends StatefulWidget {
  /// Creates the screen.
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  late final HealthController _health = HealthController(AppScope.of(context));
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _underBar = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _underBar.value = _scroll.offset > 0.5);
  }

  @override
  void dispose() {
    _health.dispose();
    _scroll.dispose();
    _underBar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.black,
    body: Stack(
      children: <Widget>[
        Positioned.fill(
          child: ListenableBuilder(listenable: _health, builder: (context, _) => _content(context)),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: ShellMetrics.contentMaxWidth),
              child: ValueListenableBuilder<bool>(
                valueListenable: _underBar,
                builder: (context, underneath, _) => _bar(context, underneath),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _bar(BuildContext context, bool underneath) => GlassTopBar(
    contentUnderneath: underneath,
    leading: Row(
      children: <Widget>[
        IconCircleButton(
          // The bar runs left to right in both languages: back points left.
          icon: const Flip(child: GlyphIcon(Glyph.chevron, size: 16)),
          semanticLabel: context.l10n.actionBack,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: ReadingDirection(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                header: true,
                child: Text(
                  context.l10n.healthTitle,
                  style: AppText.heading.copyWith(shadows: glassTextShadows),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _content(BuildContext context) {
    final text = HealthText(context);
    // The switch may be turned off while the page stays open.
    final ready = _health.status == HealthStatus.ready;
    final problem = text.problem(_health);
    return AnalyticsLayout(
      controller: _scroll,
      inShell: false,
      top: problem == null
          ? const SizedBox.shrink()
          : DepthTile(
              child: HealthNote(
                problem,
                detail: _health.errorDetails,
                action: text.action(_health),
                onAction: _health.connect,
              ),
            ),
      main: <Widget>[if (ready) _sleep(text)],
      side: <Widget>[if (ready) _heart(text)],
      foot: ready
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding),
              child: Text(text.l10n.healthDayNote, style: AppText.meta),
            )
          : null,
    );
  }

  Widget _sleep(HealthText text) {
    final l10n = text.l10n;
    final days = _health.days;
    final withSleep = days.reversed.where((day) => day.hasSleep).toList();
    if (withSleep.isEmpty) {
      return _Empty(
        title: l10n.healthSleep,
        message: text.noSleep(_health),
        detail: _health.unread.sleep ? _health.errorDetails : null,
      );
    }
    return _Block(
      title: l10n.healthSleep,
      chart: BarChart(
        points: <ChartPoint>[
          for (final day in days)
            _point(
              text,
              day,
              value: day.hasSleep ? day.asleep.inMinutes / 60 : null,
              label: day.hasSleep ? text.duration(day.asleep) : null,
            ),
        ],
        semanticLabel: l10n.healthSleepChart,
        height: 150,
        minTickStep: 1,
      ),
      rows: <Widget>[
        for (final day in withSleep)
          GroupedRow(
            title: text.day(day),
            subtitle: text.times(day),
            value: text.duration(day.asleep),
          ),
      ],
    );
  }

  Widget _heart(HealthText text) {
    final l10n = text.l10n;
    final days = _health.days;
    final withHeart = days.reversed.where((day) => day.heart != null).toList();
    if (withHeart.isEmpty) {
      return _Empty(
        title: l10n.healthHeart,
        message: text.noHeart(_health),
        detail: _health.unread.heart ? _health.errorDetails : null,
      );
    }
    return _Block(
      title: l10n.healthHeart,
      chart: AreaLineChart(
        points: <ChartPoint>[
          for (final day in days)
            _point(
              text,
              day,
              value: day.heart?.average.toDouble(),
              label: day.heart == null ? null : text.bpm(day.heart!.average),
            ),
        ],
        semanticLabel: l10n.healthHeartChart,
        height: 150,
        zeroBased: false,
        bridgeGaps: true,
        minTickStep: 1,
      ),
      rows: <Widget>[
        for (final day in withHeart)
          GroupedRow(
            title: text.day(day),
            subtitle: text.extremes(day.heart!),
            value: text.bpm(day.heart!.average),
          ),
      ],
    );
  }

  ChartPoint _point(HealthText text, HealthDay day, {double? value, String? label}) => ChartPoint(
    value: value,
    label: text.day(day),
    valueLabel: label ?? text.l10n.healthNoData,
    axisLabel: text.weekday(day),
  );
}

class _Block extends StatelessWidget {
  const _Block({required this.title, required this.chart, required this.rows});

  final String title;
  final Widget chart;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      DepthTile(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(header: true, child: Text(title, style: AppText.caption)),
            const SizedBox(height: AppSpacing.md),
            chart,
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.tileGap),
      GroupedList(children: rows),
    ],
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.title, required this.message, this.detail});

  final String title;
  final String message;
  final String? detail;

  @override
  Widget build(BuildContext context) => DepthTile(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(header: true, child: Text(title, style: AppText.caption)),
        const SizedBox(height: AppSpacing.sm),
        HealthNote(message, detail: detail),
      ],
    ),
  );
}
