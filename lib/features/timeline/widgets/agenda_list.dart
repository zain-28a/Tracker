import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';

import '../../../core/motion/app_curves.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/timeline/engine/timeline_index.dart';
import '../../../ui/timeline/timeline.dart';
import '../timeline_model.dart';
import '../timeline_rows.dart';
import '../timeline_words.dart';
import 'item_row.dart';
import 'rows_sliver.dart';

/// Everything on the timeline as a list by day, tied to the thread.
///
/// Whoever is moved leads: the thread takes the list along, so that it begins
/// with what is at the left edge, and a scrolled list carries the thread to
/// what it shows. Days light as a whole: the days the thread shows any of,
/// and the day at the top of a list that leads. The rest step back.
class AgendaList extends StatefulWidget {
  /// Creates the list.
  const AgendaList({
    super.key,
    required this.rows,
    required this.model,
    required this.words,
    required this.controller,
    required this.onSelect,
    this.bottomInset = 0,
  });

  /// The rows.
  final AgendaRows rows;

  /// The records behind them.
  final TimelineModel model;

  /// Writes them.
  final TimelineWords words;

  /// The thread.
  final TimelineController controller;

  /// A row was tapped.
  final ValueChanged<String> onSelect;

  /// What the bottom bar covers.
  final double bottomInset;

  @override
  State<AgendaList> createState() => AgendaListState();
}

/// The state of an [AgendaList], through which the thread takes the lead back.
class AgendaListState extends State<AgendaList> {
  final ScrollController _scroll = ScrollController();

  /// Whether a finger or the wheel moves the list.
  bool _leads = false;
  double _target = 0;

  /// The first row of the lit days and the first past them.
  (int, int) _lit = (0, 0);

  /// The selected item the list has shown last.
  String? _selected;

  AgendaRows get _rows => widget.rows;

  @override
  void initState() {
    super.initState();
    widget.controller.moves.addListener(_follow);
    WidgetsBinding.instance.addPostFrameCallback((_) => _settle());
  }

  @override
  void didUpdateWidget(AgendaList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.moves.removeListener(_follow);
      widget.controller.moves.addListener(_follow);
    }
    if (oldWidget.rows != widget.rows) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _settle());
    }
    final selected = widget.controller.selectedId;
    if (selected != _selected) {
      _selected = selected;
      if (selected != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _show(selected));
      }
    }
  }

  @override
  void dispose() {
    widget.controller.moves.removeListener(_follow);
    _scroll.dispose();
    super.dispose();
  }

  /// A finger came down on the thread: the list lets go.
  void yieldLead() {
    if (!_leads) return;
    _leads = false;
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.offset);
  }

  /// Goes at once to where the thread is.
  void _settle() {
    if (!mounted || !_scroll.hasClients || _leads) return;
    final leading = widget.controller.leading;
    if (leading == null) return;
    _target = _clamped(_rows.offsetAt(msOf(leading)));
    _scroll.jumpTo(_target);
    _mark();
  }

  /// Brings the row of the item chosen on the thread into view.
  void _show(String id) {
    if (!mounted || !_scroll.hasClients || widget.controller.isMoving) return;
    final i = _rows.rows.indexWhere((row) => row.id == id && row.kind == AgendaRowKind.item);
    if (i < 0) return;
    final top = _rows.topOf(i);
    final height = _scroll.position.viewportDimension - widget.bottomInset;
    if (top >= _scroll.offset && top + _rows.itemExtent <= _scroll.offset + height) return;
    _glideTo(_clamped(top - _rows.dayExtent));
  }

  double _clamped(double offset) => offset.clamp(0.0, _scroll.position.maxScrollExtent);

  void _follow() {
    _mark();
    if (_leads || !_scroll.hasClients) return;
    final target = _clamped(_rows.offsetAt(msOf(widget.controller.leading!)));
    if (target == _target) return;
    _target = target;
    _glideTo(target);
  }

  void _glideTo(double target) {
    final distance = (target - _scroll.offset).abs();
    final glides =
        MotionPolicy.of(context).allowsSpatial &&
        distance < _scroll.position.viewportDimension * 1.5;
    if (glides) {
      _scroll.animateTo(target, duration: AppDurations.medium, curve: AppCurves.standard);
    } else {
      _scroll.jumpTo(target);
    }
  }

  void _mark() {
    final range = widget.controller.visibleRange;
    final leading = widget.controller.leading;
    if (range == null || leading == null || _rows.rows.isEmpty) return;
    var first = _rows.rule.dateOf(leading);
    // A row part way out at the top is still on screen, and stays lit though
    // the thread has passed into an empty day after it.
    if (_leads && _scroll.hasClients) {
      final top = _rows.rows[_rows.indexAt(_scroll.offset)].date;
      if (top.isBefore(first)) first = top;
    }
    final last = _rows.rule.dateOf(range.$2.subtract(const Duration(milliseconds: 1)));
    final lit = _rows.daysBetween(first, last);
    if (lit != _lit) setState(() => _lit = lit);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    switch (notification) {
      case UserScrollNotification(:final direction) when direction != ScrollDirection.idle:
        _leads = true;
      case ScrollUpdateNotification() when _leads && _rows.rows.isNotEmpty:
        final metrics = notification.metrics;
        final offset = metrics.pixels.clamp(0.0, metrics.maxScrollExtent);
        // Pulled past its end the list shows nothing new, and the thread rests.
        final delta = notification.scrollDelta ?? 0;
        if (offset == (metrics.pixels - delta).clamp(0.0, metrics.maxScrollExtent)) break;
        widget.controller.lead(DateTime.fromMillisecondsSinceEpoch(_rows.msAt(offset).round()));
        _mark();
      case ScrollEndNotification():
        _leads = false;
        _target = _scroll.offset;
      case _:
    }
    _tellBars(notification.metrics, notification.context);
    // The shell reads what lies under its bars from what is told above.
    return true;
  }

  /// The list lies under the bottom bar but never under the top one.
  void _tellBars(ScrollMetrics metrics, BuildContext? context) {
    if (context == null || !context.mounted) return;
    ScrollMetricsNotification(
      metrics: FixedScrollMetrics(
        minScrollExtent: metrics.pixels,
        maxScrollExtent: metrics.maxScrollExtent,
        pixels: metrics.pixels,
        viewportDimension: metrics.viewportDimension,
        axisDirection: metrics.axisDirection,
        devicePixelRatio: metrics.devicePixelRatio,
      ),
      context: this.context,
    ).dispatch(this.context);
  }

  @override
  Widget build(BuildContext context) {
    final scale = (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(1.0, 2.0);
    _rows
      ..dayExtent = 38 * scale
      ..itemExtent = 54 * scale;
    final rows = _rows.rows;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        if (notification.depth != 0) return false;
        _tellBars(notification.metrics, notification.context);
        return true;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: LayoutBuilder(
          builder: (context, constraints) => CustomScrollView(
            controller: _scroll,
            primary: false,
            slivers: <Widget>[
              SliverPadding(
                // The last row can come to the top as well: there it leads.
                padding: EdgeInsets.only(
                  bottom: (constraints.maxHeight - _rows.itemExtent).clamp(
                    widget.bottomInset,
                    double.infinity,
                  ),
                ),
                sliver: RowsSliver(rows: _rows, itemBuilder: (context, i) => _buildRow(rows[i], i)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(AgendaRow row, int i) {
    final id = row.id;
    if (id == null) return _buildDay(row, i);
    final item = widget.model[id];
    if (item == null) return const SizedBox.shrink();
    return AnimatedOpacity(
      opacity: _isLit(i) ? 1 : 0.42,
      duration: _fade,
      curve: AppCurves.standard,
      child: ItemRow(
        key: ValueKey<(AgendaRowKind, String)>((row.kind, id)),
        item: item,
        words: widget.words,
        isDeadline: row.kind == AgendaRowKind.deadline,
        isOverdue: row.kind == AgendaRowKind.item && _rows.overdue.contains(id),
        isSelected: widget.controller.selectedId == id,
        onPressed: () => widget.onSelect(id),
      ),
    );
  }

  bool _isLit(int i) => i >= _lit.$1 && i < _lit.$2;

  /// How long a day takes to light or to step back.
  Duration get _fade => MotionPolicy.of(context).animates ? AppDurations.base : Duration.zero;

  Widget _buildDay(AgendaRow row, int i) => Align(
    alignment: AlignmentDirectional.bottomStart,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xs),
      child: Semantics(
        header: true,
        child: AnimatedDefaultTextStyle(
          style: AppText.tileTitle.copyWith(color: _isLit(i) ? AppColors.soft : AppColors.faint),
          duration: _fade,
          curve: AppCurves.standard,
          child: Text(widget.words.day(row.date), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    ),
  );
}
