import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../../core/feedback/feedback_service.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/spring_controller.dart';

/// Where the row of main screens stands: the one source of truth for a finger
/// that drags it, a tapped tab, and the bottom bar that shows it.
///
/// It notifies on every frame of a movement. [page] changes once, when the
/// next page is settled on.
///
/// **Distant pages.** Tapping a tab two or more pages away slides straight to
/// it. The page is given the place next to the present one for the length of
/// the slide (a *leap*), so the ones between never show, while [position]
/// still runs over their indices for the bar.
class ShellPagerController extends ChangeNotifier {
  /// Creates a controller over [count] pages.
  ShellPagerController({
    required TickerProvider vsync,
    required this.count,
    int page = 0,
    this.leaps = true,
  }) : _page = ValueNotifier<int>(page),
       _scroll = SpringController(
         vsync: vsync,
         value: page.toDouble(),
         tolerance: const Tolerance(distance: 0.0004, velocity: 0.01),
       ) {
    _scroll.addListener(notifyListeners);
  }

  /// How many pages there are.
  final int count;

  /// Whether a distant page comes straight in. Without it the ones between pass
  /// by, for a row whose place a finger holds elsewhere.
  final bool leaps;

  final ValueNotifier<int> _page;

  /// How far the row has moved, in pages. Equal to [position] except in a leap.
  final SpringController _scroll;

  /// The places of pages that are not at their own index: only in a leap.
  final Map<int, double> _places = <int, double>{};

  /// The leap as a line from one scroll and position to another.
  ({double scroll, double position, double toScroll, double toPosition})? _leap;

  bool _dragging = false;

  /// The page that is open, or being settled on.
  ValueListenable<int> get page => _page;

  /// Whether the row is being moved, by a finger or a spring.
  bool get isMoving => _dragging || _scroll.isAnimating;

  /// Where the row stands in page indices: 1.5 is half way between the second
  /// and the third page.
  double get position {
    final scroll = _scroll.value;
    final leap = _leap;
    if (leap == null) return scroll;
    final t = (scroll - leap.scroll) / (leap.toScroll - leap.scroll);
    return leap.position + (leap.toPosition - leap.position) * t;
  }

  /// The speed of [position], in pages per second.
  double get velocity {
    if (!_scroll.isAnimating) return 0;
    final leap = _leap;
    final pace = leap == null
        ? 1.0
        : (leap.toPosition - leap.position) / (leap.toScroll - leap.scroll);
    return _scroll.velocity * pace;
  }

  /// How many pages to the right of the screen's own place page [index] is, or
  /// `null` when it has no place at present.
  double? offsetOf(int index) {
    final place = _leap == null ? index.toDouble() : _places[index];
    return place == null ? null : place - _scroll.value;
  }

  /// The part of a step that a page fills; the rest is the gap. Set by the
  /// pager, which knows its width.
  double _share = 1;

  /// The width of a step in pixels. Set by the pager.
  double _step = 400;

  /// Whether any of page [index] is on the screen. A spring that swings a hair
  /// past its page shows only the gap.
  bool isVisible(int index) {
    final offset = offsetOf(index);
    return offset != null && offset.abs() < _share - 0.0005;
  }

  /// Slides to page [index]. Reduced motion shows it at once.
  void goTo(int index, {required MotionPolicy policy}) {
    assert(index >= 0 && index < count);
    _dragging = false;
    if (!policy.allowsSpatial) {
      _rest(index);
      return;
    }
    _settle(index, leaps ? _placeFor(index) : index.toDouble(), policy: policy);
  }

  /// The place page [index] slides from: its own, or one beside what is on the
  /// screen when others would pass before it.
  double _placeFor(int index) {
    final scroll = _scroll.value;
    final known = _leap == null ? index.toDouble() : _places[index];
    if (known != null) {
      final passed = (known - scroll).abs();
      if (_leap != null || passed < 2 && (passed <= 1 || scroll != scroll.roundToDouble())) {
        return known;
      }
    }
    if (_leap == null) {
      for (var i = 0; i < count; i++) {
        if (i != index && isVisible(i)) _places[i] = i.toDouble();
      }
    }
    final ahead = index > position;
    final place = ahead ? scroll.ceilToDouble() + 1 : scroll.floorToDouble() - 1;
    _places
      ..removeWhere((_, taken) => taken == place)
      ..[index] = place;
    _leap = (scroll: scroll, position: position, toScroll: place, toPosition: index.toDouble());
    return place;
  }

  void _settle(int index, double place, {required MotionPolicy policy, double? velocity}) {
    if (_leap != null && _leap!.toScroll != place && _scroll.value != place) {
      // Turned round in a leap: the bar runs straight to the other page.
      _leap = (
        scroll: _scroll.value,
        position: position,
        toScroll: place,
        toPosition: index.toDouble(),
      );
    }
    _page.value = index;
    _scroll
        .animateTo(
          place,
          spring: AppSprings.travel,
          velocity: velocity,
          restWithin: 0.5 / _step,
          policy: policy,
        )
        .whenCompleteOrCancel(() {
          if (!_disposed && !isMoving) _rest(index);
        });
    if (!_scroll.isAnimating) _rest(index);
  }

  /// Everything back at its own place, with page [index] on the screen.
  void _rest(int index) {
    _leap = null;
    _places.clear();
    _page.value = index;
    _scroll.jumpTo(index.toDouble());
  }

  /// The finger has taken hold of the row, wherever it is.
  void startDrag() {
    _dragging = true;
    _scroll.stop();
    notifyListeners();
  }

  (double, double) get _ends {
    if (_leap == null) return (0, count - 1.0);
    final places = _places.values;
    return (places.reduce(math.min), places.reduce(math.max));
  }

  /// The finger moved the row by [delta] pages. Past the ends it gives less
  /// and less.
  void dragBy(double delta) {
    if (!_dragging) return;
    final (first, last) = _ends;
    final scroll = _scroll.value;
    final past = math.max(first - scroll, scroll - last);
    final outward = (scroll <= first && delta < 0) || (scroll >= last && delta > 0);
    final room = 1 - past.clamp(0.0, 1.0);
    _scroll.jumpTo(scroll + (outward ? delta * 0.45 * room * room : delta));
  }

  /// The finger put [position] itself somewhere, by dragging the mark on the
  /// bar instead of the pages.
  void dragTo(double position) {
    if (!_dragging) return;
    final leap = _leap;
    final (first, last) = _ends;
    final scroll = leap == null
        ? position
        : leap.scroll +
              (position - leap.position) /
                  (leap.toPosition - leap.position) *
                  (leap.toScroll - leap.scroll);
    _scroll.jumpTo(scroll.clamp(first, last));
  }

  /// The finger let go at [velocity] pages per second. Returns whether another
  /// page is being settled on.
  bool endDrag(double velocity, {required MotionPolicy policy}) {
    if (!_dragging) return false;
    _dragging = false;
    final (first, last) = _ends;
    final scroll = _scroll.value;
    final target = switch (velocity) {
      > _fling => scroll.floorToDouble() + 1,
      < -_fling => scroll.ceilToDouble() - 1,
      _ => scroll.roundToDouble(),
    }.clamp(first, last);
    var index = target.toInt();
    if (_leap != null) {
      final nearest = _places.entries.reduce(
        (a, b) => (a.value - target).abs() <= (b.value - target).abs() ? a : b,
      );
      index = nearest.key;
    }
    final changed = index != _page.value;
    _settle(
      index,
      _leap == null ? target.toDouble() : _places[index]!,
      velocity: velocity.clamp(-8.0, 8.0),
      policy: policy,
    );
    return changed;
  }

  /// The slowest release, in pages per second, that turns the page by itself.
  static const double _fling = 0.7;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _scroll.dispose();
    _page.dispose();
    super.dispose();
  }
}

/// The main screens side by side, left to right in every language, turned with
/// a finger or through the controller.
///
/// A page is built on its first visit, or as soon as a finger comes down beside
/// it, and kept alive with its scroll position. Pages off the screen neither
/// paint nor animate. Horizontal controls inside a page keep their touches:
/// they sit deeper and win them.
class ShellPager extends StatefulWidget {
  /// Creates the pager.
  const ShellPager({
    super.key,
    required this.controller,
    required this.builder,
    this.swipes = true,
  });

  /// Where the row stands.
  final ShellPagerController controller;

  /// Builds a page.
  final IndexedWidgetBuilder builder;

  /// Whether a finger on a page turns it. Without it only the controller does.
  final bool swipes;

  /// The black between two pages while they move.
  static const double gap = 14;

  @override
  State<ShellPager> createState() => _ShellPagerState();
}

class _ShellPagerState extends State<ShellPager> {
  late final Set<int> _built = <int>{widget.controller.page.value};

  ShellPagerController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_buildVisible);
  }

  @override
  void dispose() {
    _controller.removeListener(_buildVisible);
    super.dispose();
  }

  /// The page being gone to is built at once, a moment before it shows.
  void _buildVisible() => _ensure(<int>[
    _controller.page.value,
    for (var i = 0; i < _controller.count; i++)
      if (_controller.isVisible(i)) i,
  ]);

  void _ensure(Iterable<int> pages) {
    if (!_built.containsAll(pages)) setState(() => _built.addAll(pages));
  }

  /// A finger is down: whatever it does next, the neighbours are ready.
  void _warm() {
    final page = _controller.page.value;
    _ensure(<int>[if (page > 0) page - 1, if (page < _controller.count - 1) page + 1]);
  }

  void _end(double velocity) {
    if (_controller.endDrag(velocity, policy: MotionPolicy.of(context))) {
      FeedbackScope.of(context).play(FeedbackToken.selection);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final step = constraints.maxWidth + ShellPager.gap;
      _controller
        .._share = constraints.maxWidth / step
        .._step = step;
      final edges = MediaQuery.systemGestureInsetsOf(context);
      return RawGestureDetector(
        excludeFromSemantics: true,
        gestures: <Type, GestureRecognizerFactory>{
          if (widget.swipes)
            _PageDragRecognizer: GestureRecognizerFactoryWithHandlers<_PageDragRecognizer>(
              _PageDragRecognizer.new,
              (recognizer) => recognizer
                // The system's back gesture starts at the edges of the screen.
                ..allowed = Rect.fromLTRB(
                  edges.left,
                  0,
                  constraints.maxWidth - edges.right,
                  double.infinity,
                )
                ..onDown = ((_) => _warm())
                ..onStart = ((_) => _controller.startDrag())
                ..onUpdate = ((d) => _controller.dragBy(-d.delta.dx / step))
                ..onEnd = ((d) => _end(-d.velocity.pixelsPerSecond.dx / step)),
            ),
        },
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              for (var i = 0; i < _controller.count; i++)
                if (_built.contains(i))
                  _Page(
                    key: ValueKey<int>(i),
                    index: i,
                    controller: _controller,
                    step: step,
                    child: widget.builder(context, i),
                  ),
            ],
          ),
        ),
      );
    },
  );
}

class _Page extends StatelessWidget {
  const _Page({
    super.key,
    required this.index,
    required this.controller,
    required this.step,
    required this.child,
  });

  final int index;
  final ShellPagerController controller;
  final double step;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    child: RepaintBoundary(child: child),
    builder: (context, child) {
      final visible = controller.isVisible(index);
      final open = controller.page.value == index;
      return Offstage(
        offstage: !visible,
        child: TickerMode(
          enabled: visible,
          child: ExcludeFocus(
            excluding: !open,
            child: ExcludeSemantics(
              excluding: !open,
              child: IgnorePointer(
                ignoring: !open,
                child: Transform.translate(
                  offset: Offset(visible ? controller.offsetOf(index)! * step : 0, 0),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// A sideways drag that is sure of itself: it asks for a little more way than
/// a scroll view does, so that a scroll that leans does not turn the page, and
/// it leaves the mouse and the edges of the screen alone.
class _PageDragRecognizer extends HorizontalDragGestureRecognizer {
  _PageDragRecognizer()
    : super(
        supportedDevices: const <PointerDeviceKind>{
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
          PointerDeviceKind.invertedStylus,
          PointerDeviceKind.trackpad,
          PointerDeviceKind.unknown,
        },
      );

  /// Where a drag may begin.
  Rect allowed = Rect.largest;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      allowed.contains(event.localPosition) && super.isPointerAllowed(event);

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) => globalDistanceMoved.abs() > computeHitSlop(pointerDeviceKind, gestureSettings) * 1.3;
}
