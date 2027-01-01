import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/accessibility/screen_reader.dart';
import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/time/clock.dart';
import '../../core/time/logical_day.dart';
import 'back_to_now_pill.dart';
import 'engine/detail_bands.dart';
import 'engine/geometry.dart';
import 'engine/timeline_index.dart';
import 'engine/timeline_viewport.dart';
import 'paint/text_cache.dart';
import 'paint/timeline_painter.dart';
import 'scene/axis_builder.dart';
import 'scene/timeline_metrics.dart';
import 'scene/timeline_scene.dart';
import 'scene/timeline_text.dart';
import 'timeline_camera.dart';
import 'timeline_controller.dart';
import 'timeline_drag.dart';
import 'timeline_gestures.dart';
import 'timeline_items.dart';
import 'timeline_list.dart';
import 'timeline_strings.dart';

/// The branching timeline.
///
/// A lit thread runs left to right through everything that happened up to
/// now, a quiet one through what is planned. Logged time colours it, tasks
/// and appointments hang from it, and tasks that slipped branch off above.
///
/// It fills the space it is given and draws on black. It knows nothing of the
/// app's models: give it [data], [strings] and callbacks. When a screen
/// reader is on, it becomes a list ([TimelineList]) with the same items.
class TimelineView extends StatefulWidget {
  /// Creates a timeline.
  const TimelineView({
    super.key,
    required this.data,
    required this.strings,
    required this.clock,
    this.logicalDay = const LogicalDay(),
    this.controller,
    this.initialLevel = TimelineLevel.day,
    this.insets = EdgeInsets.zero,
    this.onSelect,
    this.onGroup,
    this.onReschedule,
    this.onStretch,
    this.opens = false,
    this.asList,
    this.autofocus = false,
  });

  /// What to show.
  final TimelineData data;

  /// Every word on it.
  final TimelineStrings strings;

  /// Tells the present.
  final Clock clock;

  /// The rule for day boundaries.
  final LogicalDay logicalDay;

  /// Steers the view and holds the selection. Optional.
  final TimelineController? controller;

  /// The level shown first, with now a little right of the middle.
  final TimelineLevel initialLevel;

  /// What floating bars cover at the top and the bottom. The thread's light
  /// still runs edge to edge.
  final EdgeInsets insets;

  /// An item was tapped (its id), or the ground (null).
  final ValueChanged<String?>? onSelect;

  /// A group was tapped that no zoom can take apart: too many items at one
  /// moment, or more overdue tasks than there are lanes. Without this the
  /// first of them is selected.
  final ValueChanged<List<String>>? onGroup;

  /// An open task, an appointment or a logged range with bounds was dropped at
  /// a new start; its length stays. Without this nothing can be dragged.
  final void Function(String id, DateTime start)? onReschedule;

  /// An end of the selected item was dragged: it now lasts from `start` to
  /// `end`. Without this the ends stay where they are.
  final void Function(String id, DateTime start, DateTime end)? onStretch;

  /// Whether a tap or a long press on empty time points at it; see
  /// `TimelineController.opening`.
  final bool opens;

  /// Shows the list instead of the picture, or never. By default the list
  /// shows while a screen reader is on.
  final bool? asList;

  /// Whether to take the keyboard when first shown.
  final bool autofocus;

  @override
  State<TimelineView> createState() => _TimelineViewState();
}

class _TimelineViewState extends State<TimelineView> with TickerProviderStateMixin {
  final TimelineController _ownController = TimelineController();
  late final TimelineScene _scene = _newScene();
  final ValueNotifier<int> _tick = ValueNotifier(0);
  final ValueNotifier<int> _nowSide = ValueNotifier(0);
  late final SpringController _focus = SpringController(vsync: this, spring: AppSprings.snappy);
  late final AnimationController _arrival = AnimationController(
    vsync: this,
    duration: AppDurations.chartDraw,
  );

  TimelineCamera? _camera;
  TimelineDragController? _drag;
  TimelineTextCache? _texts;
  Listenable? _repaint;
  Timer? _clockTimer;
  MotionPolicy _policy = MotionPolicy.full;
  TimelineMetrics? _metrics;
  String? _focusedId;

  TimelineController get _controller => widget.controller ?? _ownController;

  double get _nowMs => msOf(widget.clock.now());

  TimelineScene _newScene() =>
      TimelineScene(data: widget.data, logicalDay: widget.logicalDay, strings: widget.strings);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onSelection);
    _focusedId = _controller.selectedId;
    if (_focusedId != null) _focus.jumpTo(1);
    // At the closest zoom ten seconds are half a pixel.
    _clockTimer = Timer.periodic(const Duration(seconds: 10), (_) => _tick.value++);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final policy = MotionPolicy.of(context);
    if (_camera == null) {
      policy.allowsSpatial ? _arrival.forward() : _arrival.value = 1;
    }
    _policy = policy;
    _scene.memory.fadeSeconds = policy.animates ? 0.15 : 0;
    _camera?.policy = policy;
    _drag?.policy = policy;
    _refreshTexts();
  }

  void _refreshTexts() {
    // Beyond this the labels would crowd out the picture; the list serves
    // larger sizes.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.35);
    final texts = _texts;
    if (texts != null && texts.scaler == scaler && texts.direction == widget.strings.direction) {
      return;
    }
    texts?.dispose();
    _texts = TimelineTextCache(direction: widget.strings.direction, scaler: scaler);
    _scene.resetText();
  }

  @override
  void didUpdateWidget(TimelineView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.controller ?? _ownController;
    if (before != _controller) {
      before.removeListener(_onSelection);
      _controller.addListener(_onSelection);
      final camera = _camera;
      if (camera != null) {
        before.detach(camera);
        _attach(camera);
      }
      _onSelection();
    }
    _scene.update(widget.data, widget.logicalDay);
    if (oldWidget.strings != widget.strings) {
      _scene.strings = widget.strings;
      _refreshTexts();
      _scene.resetText();
    }
    _camera?.limits = _limits();
    _tick.value++;
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _controller.removeListener(_onSelection);
    final camera = _camera;
    if (camera != null) _controller.detach(camera);
    _drag?.dispose();
    camera?.dispose();
    _focus.dispose();
    _arrival.dispose();
    _texts?.dispose();
    _tick.dispose();
    _nowSide.dispose();
    _ownController.dispose();
    super.dispose();
  }

  TimelineLimits _limits() {
    // A year of open space on either side of what there is.
    const margin = 366 * kMsPerDay;
    final now = _nowMs;
    final (first, last) = _scene.index(now).extent ?? (now, now);
    return TimelineLimits(
      firstMs: math.min(first, now) - margin,
      lastMs: math.max(last, now) + margin,
    );
  }

  TimelineCamera _cameraFor(double width) {
    final camera = _camera;
    if (camera != null) {
      if (camera.viewport.width != width) {
        camera.resize(width);
        // Now may have come into view or left it; this runs during layout.
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (mounted) _updateNowSide();
        });
      }
      return camera;
    }
    final start = TimelineViewport(
      centerMs: _nowMs,
      logScale: widget.initialLevel.logScaleFor(width),
      width: width,
    ).placing(_nowMs, width * TimelineController.nowAnchor);
    final created = _camera = TimelineCamera(
      vsync: this,
      viewport: start,
      limits: _limits(),
      policy: _policy,
      feedback: FeedbackScope.of(context),
    );
    final drag = _drag = TimelineDragController(
      vsync: this,
      camera: created,
      feedback: FeedbackScope.of(context),
      policy: _policy,
    );
    _repaint = Listenable.merge([created, drag, _focus, _arrival, _tick]);
    created.addListener(_updateNowSide);
    _tick.addListener(_updateNowSide);
    _attach(created);
    return created;
  }

  void _attach(TimelineCamera camera) =>
      _controller.attach(camera, nowMs: () => _nowMs, reveal: _reveal);

  void _updateNowSide() {
    final viewport = _camera!.viewport;
    final x = viewport.xOf(_nowMs);
    // Once the chip over now is gone, so that the two take turns.
    final reach = (_texts!.widthOf(AxisBuilder.chipText(widget.strings, _nowMs)) + 16) / 2;
    _nowSide.value = x < -reach
        ? -1
        : x > viewport.width + reach
        ? 1
        : 0;
  }

  void _onSelection() {
    final id = _controller.selectedId;
    if (id != null) _focusedId = id;
    final target = id == null ? 0.0 : 1.0;
    if (_focus.target != target) {
      _focus.animateTo(target, policy: _policy);
    } else {
      _tick.value++;
    }
  }

  bool _reveal(String id) {
    final camera = _camera!;
    final index = _scene.index(_nowMs);
    final span = index.spansById[id];
    final point = index.points[id];
    if (span == null && point == null) return false;
    final ms = span != null
        ? (msOf(span.start) + (span.end == null ? _nowMs : msOf(span.end!))) / 2
        : index.overdue.contains(id)
        ? _nowMs
        : index.anchors[id]!;
    // Close enough that a day has room for names.
    final closeUp = TimelineLevel.day.logScaleFor(camera.viewport.width);
    camera.flyTo(
      TimelineViewport(
        centerMs: ms,
        logScale: math.max(camera.destination.logScale, closeUp),
        width: camera.viewport.width,
      ),
    );
    return true;
  }

  TimelinePicture _pictureFor(Size size) {
    final insets = widget.insets;
    final texts = _texts!;
    final metrics = _metrics = TimelineMetrics(
      width: size.width,
      height: size.height,
      insetTop: insets.top,
      insetBottom: insets.bottom,
      textScale: texts.scaler.scale(10) / 10,
    );
    final camera = _camera!;
    final (viewport, opacity) = camera.shown;
    // A spring rests close to its target, not on it.
    final focus = (_focus.isAnimating ? _focus.value : _focus.target).clamp(0.0, 1.0);
    final frame = _scene.build(
      viewport: viewport,
      nowMs: _nowMs,
      metrics: metrics,
      measurer: texts,
      maxPxPerDay: camera.limits.maxPxPerDay,
      seconds: SchedulerBinding.instance.currentSystemFrameTimeStamp.inMicroseconds / 1e6,
      selectedId: _focusedId,
      focus: focus,
      drag: _drag!.value,
      opening: _controller.opening,
      canStretch: widget.onStretch != null,
      pill: _pillBox(viewport, metrics, texts),
    );
    if (_scene.memory.isSettling) {
      SchedulerBinding.instance
        ..addPostFrameCallback((_) {
          if (mounted) _tick.value++;
        })
        ..ensureVisualUpdate();
    }
    return TimelinePicture(
      frame: frame,
      metrics: metrics,
      opacity: opacity,
      arrival: _arrival.value,
      focus: focus,
    );
  }

  TimelineText get _pillText => TimelineText(TimelineTextRole.chip, widget.strings.backToNow);

  Box? _pillBox(TimelineViewport viewport, TimelineMetrics m, TimelineTextCache texts) {
    if (_nowSide.value == 0) return null;
    final width = texts.widthOf(_pillText) + BackToNowPill.chrome;
    final left = _nowSide.value < 0 ? AppSpacing.md : viewport.width - AppSpacing.md - width;
    return Box.at(left, m.axisY - BackToNowPill.height / 2, width, BackToNowPill.height);
  }

  @override
  Widget build(BuildContext context) => ScreenReaderBuilder(
    builder: (context, isReading) => _build(context, widget.asList ?? isReading),
  );

  Widget _build(BuildContext context, bool asList) {
    if (asList) {
      return TimelineList(
        data: widget.data,
        strings: widget.strings,
        clock: widget.clock,
        logicalDay: widget.logicalDay,
        insets: widget.insets,
        controller: _controller,
        onSelect: widget.onSelect,
      );
    }
    return GeometryLtr(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (size.isEmpty) return const SizedBox.shrink();
          final camera = _cameraFor(size.width);
          return TimelineGestures(
            camera: camera,
            drag: _drag!,
            scene: _scene,
            controller: _controller,
            nowMs: () => _nowMs,
            threadY: () => _metrics?.threadY ?? size.height / 2,
            onSelect: widget.onSelect,
            onGroup: widget.onGroup,
            onReschedule: widget.onReschedule,
            onStretch: widget.onStretch,
            opens: widget.opens,
            autofocus: widget.autofocus,
            semanticLabel: widget.strings.viewLabel,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: TimelinePainter(
                      pictureFor: _pictureFor,
                      texts: _texts!,
                      repaint: _repaint!,
                    ),
                    isComplex: true,
                  ),
                ),
                _buildPill(size),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPill(Size size) {
    final scale = _texts!.scaler.scale(10) / 10;
    final axisY = TimelineMetrics(
      width: size.width,
      height: size.height,
      insetTop: widget.insets.top,
      insetBottom: widget.insets.bottom,
      textScale: scale,
    ).axisY;
    return ValueListenableBuilder(
      valueListenable: _nowSide,
      builder: (context, side, _) => Positioned(
        top: axisY - AppSizes.minTouch / 2,
        left: side < 0 ? AppSpacing.md : null,
        right: side > 0 ? AppSpacing.md : null,
        child: side == 0
            ? const SizedBox.shrink()
            : BackToNowPill(
                key: ValueKey(side),
                isPast: side < 0,
                text: _pillText,
                texts: _texts!,
                onPressed: _controller.goToNow,
              ),
      ),
    );
  }
}
